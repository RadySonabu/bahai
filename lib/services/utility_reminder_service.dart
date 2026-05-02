import '../data/repositories/utility_repository.dart';
import 'notification_service.dart';

class UtilityReminderService {
  UtilityReminderService._();
  static final UtilityReminderService instance =
      UtilityReminderService._();

  final _repo = UtilityRepository.instance;
  final _notif = NotificationService();

  /// On app start: schedule notifications for meters due within 3 days
  /// and on billing day itself (if no recent reading).
  Future<void> run() async {
    final dueMeters = _repo.getMetersDueForReading(withinDays: 3);
    for (final meter in dueMeters) {
      final now = DateTime.now();
      // Schedule 3-day warning
      await _notif.scheduleMeterReading(
        meterId: meter.id,
        utilityName: meter.utilityType.label,
        daysUntilBilling: meter.billingDayOfMonth != null
            ? _daysUntilBilling(
                now, meter.billingDayOfMonth!)
            : 3,
        billingDay: meter.billingDayOfMonth,
      );
    }
  }

  /// Cancel notifications for a deactivated meter.
  Future<void> cancelForMeter(String meterId) async {
    await _notif.cancelMeterReading(meterId);
  }

  /// Reschedule after a reading is saved.
  Future<void> rescheduleAfterReading(String meterId) async {
    await _notif.cancelMeterReading(meterId);
    final meter = _repo.getMeterById(meterId);
    if (meter == null || !meter.isActive) return;
    if (meter.billingDayOfMonth == null) return;
    await run();
  }

  int _daysUntilBilling(DateTime now, int billingDay) {
    var billingDate =
        DateTime(now.year, now.month, billingDay);
    if (billingDate.isBefore(now)) {
      billingDate =
          DateTime(now.year, now.month + 1, billingDay);
    }
    return billingDate.difference(now).inDays;
  }
}
