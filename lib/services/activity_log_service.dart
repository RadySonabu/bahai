import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/app_constants.dart';
import '../data/models/activity_log.dart';
import '../data/models/user.dart';

class ActivityLogService {
  static final ActivityLogService _instance = ActivityLogService._internal();
  factory ActivityLogService() => _instance;
  ActivityLogService._internal();

  static const _uuid = Uuid();

  Future<void> log({
    required ActivityAction action,
    required EntityType entityType,
    required String entityId,
    required String entityName,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final settingsBox = Hive.box(AppConstants.settingsBox);
      final currentUserId =
          settingsBox.get(AppConstants.currentUserIdKey) as String?;

      if (currentUserId == null) return;

      final usersBox = Hive.box<User>(AppConstants.usersBox);
      final user = usersBox.get(currentUserId);

      if (user == null) return;

      final logBox = Hive.box<ActivityLog>(AppConstants.activityLogBox);
      final entry = ActivityLog(
        id: _uuid.v4(),
        userId: user.id,
        userName: user.name,
        userAvatarColor: user.avatarColor,
        actionIndex: action.index,
        entityTypeIndex: entityType.index,
        entityId: entityId,
        entityName: entityName,
        metadataJson: metadata != null
            ? ActivityLog.encodeMetadata(metadata)
            : '{}',
        timestamp: DateTime.now(),
      );
      await logBox.put(entry.id, entry);
    } catch (_) {
      // Silently ignore logging errors to avoid disrupting main flows
    }
  }
}
