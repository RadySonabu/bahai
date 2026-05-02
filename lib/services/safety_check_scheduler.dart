import '../data/models/safety_item.dart';
import '../data/repositories/safety_repository.dart';
import '../services/notification_service.dart';

class SafetyCheckScheduler {
  SafetyCheckScheduler._();
  static final SafetyCheckScheduler instance = SafetyCheckScheduler._();

  final _repo = SafetyRepository.instance;

  /// Recalculates overdue/expired statuses and reschedules all notifications.
  /// Call on app start and after any safety item change.
  Future<void> run() async {
    final items = await _repo.getAll();
    final now = DateTime.now();

    for (final item in items) {
      bool changed = false;

      // Force expired if expiry date has passed
      if (item.expiryDate != null &&
          item.expiryDate!.isBefore(now) &&
          item.status != SafetyStatus.expired) {
        item.status = SafetyStatus.expired;
        changed = true;
      }

      if (changed) {
        item.updatedAt = now;
        await _repo.save(item);
      }

      // Reschedule check notification
      if (item.nextCheckDueAt != null) {
        await NotificationService().scheduleSafetyCheck(
          itemId: item.id,
          itemName: item.name,
          dueAt: item.nextCheckDueAt!,
        );
      }
    }
  }
}
