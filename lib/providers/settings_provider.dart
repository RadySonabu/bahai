import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../core/constants/app_constants.dart';

// ── Altitude-enabled toggle ────────────────────────────────────────────────

/// Persists whether altitude / barometer floor detection is enabled.
/// Defaults to true on first launch.
final altitudeEnabledProvider =
    NotifierProvider<AltitudeEnabledNotifier, bool>(
  AltitudeEnabledNotifier.new,
);

class AltitudeEnabledNotifier extends Notifier<bool> {
  Box get _box => Hive.box(AppConstants.settingsBox);

  @override
  bool build() =>
      _box.get(AppConstants.altitudeEnabledKey, defaultValue: true) as bool;

  Future<void> setEnabled(bool value) async {
    await _box.put(AppConstants.altitudeEnabledKey, value);
    state = value;
  }
}
