import 'package:hive/hive.dart';
import '../models/utility_meter.dart';
import '../models/meter_reading.dart';
import '../../core/constants/app_constants.dart';

class UtilityRepository {
  UtilityRepository._();
  static final UtilityRepository instance = UtilityRepository._();

  Box<String> get _metersBox =>
      Hive.box<String>(AppConstants.utilityMetersBox);
  Box<String> get _readingsBox =>
      Hive.box<String>(AppConstants.meterReadingsBox);

  // ── Meters ─────────────────────────────────────────────────

  List<UtilityMeter> getAllMeters() => _metersBox.values
      .map((s) => UtilityMeter.fromJsonString(s))
      .toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  List<UtilityMeter> getActiveMeters() =>
      getAllMeters().where((m) => m.isActive).toList();

  List<UtilityMeter> getMetersForType(UtilityType type) =>
      getActiveMeters().where((m) => m.utilityType == type).toList();

  UtilityMeter? getMeterById(String id) {
    final s = _metersBox.get(id);
    if (s == null) return null;
    return UtilityMeter.fromJsonString(s);
  }

  Future<void> saveMeter(UtilityMeter meter) async {
    await _metersBox.put(meter.id, meter.toJsonString());
  }

  Future<void> deleteMeter(String id) async {
    await _metersBox.delete(id);
  }

  /// Returns meters whose billing day is within [withinDays] days
  /// and have no reading in the past 7 days.
  List<UtilityMeter> getMetersDueForReading({int withinDays = 3}) {
    final now = DateTime.now();
    final result = <UtilityMeter>[];
    for (final meter in getActiveMeters()) {
      if (meter.billingDayOfMonth == null) continue;
      // Next billing date this month (or next month if already passed)
      var billingDate = DateTime(
          now.year, now.month, meter.billingDayOfMonth!);
      if (billingDate.isBefore(now)) {
        billingDate = DateTime(
            now.year, now.month + 1, meter.billingDayOfMonth!);
      }
      final diff = billingDate.difference(now).inDays;
      if (diff <= withinDays) {
        // Check if a reading was recently submitted
        final latest = getLatestReading(meter.id);
        if (latest == null ||
            now.difference(latest.readingDate).inDays > 7) {
          result.add(meter);
        }
      }
    }
    return result;
  }

  // ── Readings ───────────────────────────────────────────────

  List<MeterReading> getAllReadings() => _readingsBox.values
      .map((s) => MeterReading.fromJsonString(s))
      .toList()
    ..sort((a, b) => b.readingDate.compareTo(a.readingDate));

  List<MeterReading> getReadingsForMeter(String meterId) =>
      getAllReadings()
          .where((r) => r.meterId == meterId)
          .toList();

  MeterReading? getLatestReading(String meterId) {
    final list = getReadingsForMeter(meterId);
    return list.isEmpty ? null : list.first;
  }

  /// Returns the last [n] readings for a meter, oldest first.
  List<MeterReading> getConsumptionTrend(String meterId,
      {int lastN = 6}) {
    final list = getReadingsForMeter(meterId);
    final trimmed =
        list.length > lastN ? list.sublist(0, lastN) : list;
    return trimmed.reversed.toList();
  }

  double? getMonthlyBillTotal(String meterId, int year, int month) {
    final readings = getReadingsForMeter(meterId).where((r) =>
        r.readingDate.year == year &&
        r.readingDate.month == month &&
        r.billingAmount != null);
    if (readings.isEmpty) return null;
    return readings.fold(0.0, (s, r) => s + r.billingAmount!);
  }

  /// Save a reading, computing consumption from previous reading.
  /// Returns the spike percentage if a spike is detected, otherwise null.
  Future<double?> saveReading(MeterReading reading) async {
    // Compute consumption from the latest reading (before this one)
    final prev = getLatestReading(reading.meterId);
    if (prev != null) {
      reading.previousValue = prev.readingValue;
      reading.consumption =
          reading.readingValue - prev.readingValue;
    }
    await _readingsBox.put(reading.id, reading.toJsonString());

    // Spike detection: compare vs average of last 3 readings
    if (reading.consumption != null && reading.consumption! > 0) {
      return _checkSpike(reading.meterId, reading.consumption!);
    }
    return null;
  }

  Future<void> deleteReading(String id) async {
    final reading = _readingsBox.get(id);
    if (reading == null) return;
    final r = MeterReading.fromJsonString(reading);
    await _readingsBox.delete(id);

    // Recalculate consumption for the next reading (if any)
    final list = getReadingsForMeter(r.meterId);
    // Find the reading immediately after the deleted one
    final idx =
        list.indexWhere((x) => x.readingDate.isAfter(r.readingDate));
    if (idx >= 0) {
      final next = list[idx];
      final newPrev = idx > 0 ? list[idx - 1] : null;
      if (newPrev != null) {
        next.previousValue = newPrev.readingValue;
        next.consumption = next.readingValue - newPrev.readingValue;
      } else {
        next.previousValue = null;
        next.consumption = null;
      }
      await _readingsBox.put(next.id, next.toJsonString());
    }
  }

  /// Returns spike % above average if > 30%, else null.
  double? _checkSpike(String meterId, double currentConsumption) {
    final trend = getConsumptionTrend(meterId, lastN: 4);
    if (trend.length < 2) return null;
    final prev = trend.sublist(0, trend.length - 1);
    final validPrev =
        prev.where((r) => r.consumption != null && r.consumption! > 0);
    if (validPrev.isEmpty) return null;
    final avg =
        validPrev.fold<double>(0, (s, r) => s + r.consumption!) /
            validPrev.length;
    if (avg <= 0) return null;
    final pct = (currentConsumption - avg) / avg * 100;
    return pct >= 30 ? pct : null;
  }
}
