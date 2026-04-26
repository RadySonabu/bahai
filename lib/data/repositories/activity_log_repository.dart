import '../models/activity_log.dart';

abstract class ActivityLogRepository {
  Future<List<ActivityLog>> getAll(); // sorted newest first
  Future<void> save(ActivityLog log);
  Future<void> clearAll();
}
