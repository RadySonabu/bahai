import 'package:hive_flutter/hive_flutter.dart';
import '../../models/activity_log.dart';
import '../activity_log_repository.dart';
import '../../../core/constants/app_constants.dart';

class HiveActivityLogRepository implements ActivityLogRepository {
  Box<ActivityLog> get _box =>
      Hive.box<ActivityLog>(AppConstants.activityLogBox);

  @override
  Future<List<ActivityLog>> getAll() async {
    final list = _box.values.toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  @override
  Future<void> save(ActivityLog log) async {
    await _box.put(log.id, log);
  }

  @override
  Future<void> clearAll() async {
    await _box.clear();
  }
}
