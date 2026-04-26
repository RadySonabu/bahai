import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../data/models/floor.dart';
import 'floor_provider.dart';
import 'settings_provider.dart';

// ── Altitude conversion ─────────────────────────────────────────────────────

/// International barometric formula: pressure (hPa) → altitude (metres ASL).
double pressureToAltitude(double pressureHpa) {
  return 44330.0 * (1.0 - pow(pressureHpa / 1013.25, 1.0 / 5.255));
}

/// Barometer polling interval.
/// 2 s is more than fast enough for floor detection — walking a full flight
/// of stairs takes ~10 s. 500 ms was causing the whole UI to redraw 2× per
/// second for no practical benefit.
const _kSamplingPeriod = Duration(seconds: 2);

/// Convenience wrapper around sensors_plus 6.x top-level function.
Stream<BarometerEvent> _barometerStream() =>
    barometerEventStream(samplingPeriod: _kSamplingPeriod);

// ── Smoothed altitude (8-reading rolling average) ──────────────────────────

/// Emits smoothed altitude (metres ASL) using an 8-sample rolling average.
/// autoDispose: cancels the CMAltimeter / Android barometer session as soon
/// as no widget is watching (e.g. altitude feature disabled, app backgrounded).
final smoothedAltitudeProvider =
    StreamProvider.autoDispose<double>((ref) async* {
  final buffer = <double>[];
  const bufferSize = 8;

  try {
    await for (final event in _barometerStream()) {
      final alt = pressureToAltitude(event.pressure);
      buffer.add(alt);
      if (buffer.length > bufferSize) buffer.removeAt(0);
      yield buffer.reduce((a, b) => a + b) / buffer.length;
    }
  } on PlatformException {
    throw UnsupportedError('No barometer found on this device.');
  }
});

// ── Barometer availability check ────────────────────────────────────────────

/// Resolves to true when the shared smoothed-altitude stream emits at least
/// one reading within 10 seconds; false if unavailable or no reading arrives.
///
/// Deliberately reuses [smoothedAltitudeProvider] so only ONE CMAltimeter
/// session is ever open — two concurrent sessions can prevent readings on iOS.
final barometerAvailableProvider =
    FutureProvider.autoDispose<bool>((ref) async {
  try {
    await ref
        .watch(smoothedAltitudeProvider.future)
        .timeout(const Duration(seconds: 10));
    return true;
  } catch (_) {
    return false;
  }
});

// ── Current floor detection ─────────────────────────────────────────────────

/// The floor whose altitude range contains the current smoothed altitude,
/// or null when no match (altitude unavailable, no floor calibrated, or
/// altitude tracking is disabled).
final currentFloorProvider = Provider.autoDispose<Floor?>((ref) {
  // Respect the feature toggle — no barometer work when disabled.
  final enabled = ref.watch(altitudeEnabledProvider);
  if (!enabled) return null;

  final altitude = ref.watch(smoothedAltitudeProvider).valueOrNull;
  if (altitude == null) return null;

  final floors = ref.watch(floorsProvider).valueOrNull ?? [];
  for (final floor in floors) {
    if (floor.containsAltitude(altitude)) return floor;
  }
  return null;
});

// ── Altitude status ─────────────────────────────────────────────────────────

final altitudeStatusProvider =
    Provider.autoDispose<AltitudeStatus>((ref) {
  // Check feature toggle first — avoids subscribing to barometer at all.
  final enabled = ref.watch(altitudeEnabledProvider);
  if (!enabled) return AltitudeStatus.disabled();

  final baroAvailable = ref.watch(barometerAvailableProvider);
  final altAsync = ref.watch(smoothedAltitudeProvider);
  final currentFloor = ref.watch(currentFloorProvider);
  final floors = ref.watch(floorsProvider).valueOrNull ?? [];
  final calibratedCount = floors.where((f) => f.isAltitudeCalibrated).length;

  if (baroAvailable.isLoading) return AltitudeStatus.checking();
  if (baroAvailable.valueOrNull == false || baroAvailable.hasError) {
    return AltitudeStatus.noBarometer();
  }
  if (altAsync.isLoading) return AltitudeStatus.reading();
  if (altAsync.hasError) return AltitudeStatus.noBarometer();
  if (calibratedCount == 0) {
    return AltitudeStatus.notCalibrated(altAsync.valueOrNull);
  }
  if (currentFloor != null) {
    return AltitudeStatus.floorDetected(currentFloor, altAsync.valueOrNull!);
  }
  return AltitudeStatus.betweenFloors(altAsync.valueOrNull!);
});

// ── AltitudeStatus value object ─────────────────────────────────────────────

enum AltitudeStatusKind {
  disabled,
  checking,
  noBarometer,
  reading,
  notCalibrated,
  floorDetected,
  betweenFloors,
}

class AltitudeStatus {
  final AltitudeStatusKind kind;
  final Floor? floor;
  final double? altitudeMeters;

  const AltitudeStatus._({
    required this.kind,
    this.floor,
    this.altitudeMeters,
  });

  factory AltitudeStatus.disabled() =>
      const AltitudeStatus._(kind: AltitudeStatusKind.disabled);

  factory AltitudeStatus.checking() =>
      const AltitudeStatus._(kind: AltitudeStatusKind.checking);

  factory AltitudeStatus.noBarometer() =>
      const AltitudeStatus._(kind: AltitudeStatusKind.noBarometer);

  factory AltitudeStatus.reading() =>
      const AltitudeStatus._(kind: AltitudeStatusKind.reading);

  factory AltitudeStatus.notCalibrated(double? alt) => AltitudeStatus._(
        kind: AltitudeStatusKind.notCalibrated,
        altitudeMeters: alt,
      );

  factory AltitudeStatus.floorDetected(Floor floor, double alt) =>
      AltitudeStatus._(
        kind: AltitudeStatusKind.floorDetected,
        floor: floor,
        altitudeMeters: alt,
      );

  factory AltitudeStatus.betweenFloors(double alt) => AltitudeStatus._(
        kind: AltitudeStatusKind.betweenFloors,
        altitudeMeters: alt,
      );

  bool get isDetected => kind == AltitudeStatusKind.floorDetected;

  String get altitudeLabel =>
      altitudeMeters != null ? '${altitudeMeters!.toStringAsFixed(1)} m' : '—';

  // ── Value equality ──────────────────────────────────────────────────────
  // Riverpod's Provider skips notifying listeners when the new value == the
  // old value.  Without this, every barometer tick creates a new AltitudeStatus
  // instance that is always "different", forcing every watching widget to
  // rebuild even when nothing meaningful changed.
  //
  // Altitude is compared rounded to 1 decimal (matching the display precision)
  // so a change from 15.31 → 15.34 m does NOT trigger a rebuild.

  double? get _roundedAlt =>
      altitudeMeters != null ? (altitudeMeters! * 10).roundToDouble() / 10 : null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AltitudeStatus) return false;
    return kind == other.kind &&
        floor?.id == other.floor?.id &&
        _roundedAlt == other._roundedAlt;
  }

  @override
  int get hashCode => Object.hash(kind, floor?.id, _roundedAlt);
}
