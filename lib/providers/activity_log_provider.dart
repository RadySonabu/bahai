import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/activity_log.dart';
import '../services/activity_log_service.dart';
import 'repository_providers.dart';

// ── Activity Log Service Provider ──────────────────────────────────────────

final activityLogServiceProvider = Provider<ActivityLogService>(
  (_) => ActivityLogService(),
);

// ── Activity Logs Notifier ─────────────────────────────────────────────────

class ActivityLogsNotifier extends AsyncNotifier<List<ActivityLog>> {
  @override
  Future<List<ActivityLog>> build() => _fetch();

  Future<List<ActivityLog>> _fetch() =>
      ref.read(activityLogRepositoryProvider).getAll();

  Future<void> refresh() async {
    state = AsyncData(await _fetch());
  }

  Future<void> clearAll() async {
    await ref.read(activityLogRepositoryProvider).clearAll();
    state = const AsyncData([]);
  }
}

final activityLogsProvider =
    AsyncNotifierProvider<ActivityLogsNotifier, List<ActivityLog>>(
  ActivityLogsNotifier.new,
);
