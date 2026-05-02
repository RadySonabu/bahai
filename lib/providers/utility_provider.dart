import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/utility_meter.dart';
import '../data/models/meter_reading.dart';
import '../data/repositories/utility_repository.dart';
import '../services/notification_service.dart';
import '../services/utility_reminder_service.dart';
import 'user_provider.dart';

const _uuid = Uuid();

// ── Meters ─────────────────────────────────────────────────────────────────

class UtilityMetersNotifier
    extends AsyncNotifier<List<UtilityMeter>> {
  final _repo = UtilityRepository.instance;

  @override
  Future<List<UtilityMeter>> build() async =>
      _repo.getAllMeters();

  Future<void> add(UtilityMeter meter) async {
    await _repo.saveMeter(meter);
    state = AsyncData(await _repo.getAllMeters() as List<UtilityMeter>);
    await UtilityReminderService.instance.run();
  }

  Future<void> save(UtilityMeter meter) async {
    meter.updatedAt = DateTime.now();
    await _repo.saveMeter(meter);
    state = AsyncData(_repo.getAllMeters());
    if (!meter.isActive) {
      await UtilityReminderService.instance.cancelForMeter(meter.id);
    } else {
      await UtilityReminderService.instance.run();
    }
  }

  Future<void> delete(String meterId) async {
    await _repo.deleteMeter(meterId);
    await UtilityReminderService.instance.cancelForMeter(meterId);
    state = AsyncData(_repo.getAllMeters());
  }
}

final utilityMetersProvider =
    AsyncNotifierProvider<UtilityMetersNotifier, List<UtilityMeter>>(
  UtilityMetersNotifier.new,
);

// ── Readings ───────────────────────────────────────────────────────────────

class MeterReadingsNotifier
    extends AsyncNotifier<List<MeterReading>> {
  final _repo = UtilityRepository.instance;

  @override
  Future<List<MeterReading>> build() async =>
      _repo.getAllReadings();

  Future<void> addReading({
    required String meterId,
    required double readingValue,
    String? photoPath,
    String? ocrRawResult,
    double? ocrConfidence,
    bool wasManuallyCorreected = false,
    double? billingAmount,
    String? note,
    DateTime? readingDate,
  }) async {
    final activeUser = ref.read(activeUserProvider);
    final reading = MeterReading(
      id: _uuid.v4(),
      meterId: meterId,
      readingValue: readingValue,
      photoPath: photoPath,
      ocrRawResult: ocrRawResult,
      ocrConfidence: ocrConfidence,
      wasManuallyCorreected: wasManuallyCorreected,
      billingAmount: billingAmount,
      note: note,
      readingDate: readingDate ?? DateTime.now(),
      submittedByUserId: activeUser?.id ?? 'unknown',
      createdAt: DateTime.now(),
    );
    final spikePercent = await _repo.saveReading(reading);
    state = AsyncData(_repo.getAllReadings());

    // Spike notification
    if (spikePercent != null) {
      final meter = _repo.getMeterById(meterId);
      if (meter != null) {
        await NotificationService().showUsageSpike(
          meterId: meterId,
          utilityName: meter.utilityType.label,
          spikePercent: spikePercent,
        );
      }
    }

    // Reschedule reminder
    await UtilityReminderService.instance
        .rescheduleAfterReading(meterId);
  }

  Future<void> deleteReading(String readingId) async {
    await _repo.deleteReading(readingId);
    state = AsyncData(_repo.getAllReadings());
  }
}

final meterReadingsProvider =
    AsyncNotifierProvider<MeterReadingsNotifier, List<MeterReading>>(
  MeterReadingsNotifier.new,
);

// ── Computed ───────────────────────────────────────────────────────────────

/// Readings for a specific meter, newest first.
final readingsForMeterProvider =
    Provider.family<List<MeterReading>, String>((ref, meterId) {
  final all = ref.watch(meterReadingsProvider).valueOrNull ?? [];
  return all
      .where((r) => r.meterId == meterId)
      .toList()
    ..sort((a, b) => b.readingDate.compareTo(a.readingDate));
});

/// Meters due for reading within 3 days.
final metersDueProvider = Provider<List<UtilityMeter>>((ref) {
  ref.watch(utilityMetersProvider);
  ref.watch(meterReadingsProvider);
  return UtilityRepository.instance.getMetersDueForReading();
});
