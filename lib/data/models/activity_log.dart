import 'package:hive/hive.dart';
import 'dart:convert';
part 'activity_log.g.dart';

enum ActivityAction {
  added,
  edited,
  deleted,
  assigned,
  unassigned,
  memberAdded,
  memberRemoved,
  roleChanged,
  calibrated,
  settingChanged,
  shoppingListItemAdded,
  itemLentOut,
  itemReturned,
  movingSessionStarted,
  movingSessionEnded,
  itemPacked,
  consumed,               // index 16
  locationReported,       // index 17
  choreCompleted,         // index 18
  choreReassigned,        // index 19
  choreCreated,           // index 20
  safetyItemChecked,      // index 21
  safetyItemStatusChanged,// index 22
  emergencyInfoUpdated,   // index 23
  meterReadingAdded,      // index 24
  meterReadingDeleted,    // index 25
  manualAdded,            // index 26
  manualEdited,           // index 27
  manualDeleted,          // index 28
  manualFileAttached,     // index 29
}

enum EntityType {
  item,         // 0
  room,         // 1
  floor,        // 2
  member,       // 3
  setting,      // 4
  shoppingList, // 5
  lending,      // 6
  movingSession,// 7
  chore,        // 8
  safetyItem,   // 9
  emergencyInfo,// 10
  utilityMeter, // 11
  manual,       // 12
}

@HiveType(typeId: 5)
class ActivityLog extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String userId;

  @HiveField(2)
  String userName;

  @HiveField(3)
  String userAvatarColor;

  @HiveField(4)
  int actionIndex;

  @HiveField(5)
  int entityTypeIndex;

  @HiveField(6)
  String entityId;

  @HiveField(7)
  String entityName;

  @HiveField(8)
  String metadataJson; // JSON-encoded Map<String,dynamic>

  @HiveField(9)
  DateTime timestamp;

  ActivityLog({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userAvatarColor,
    required this.actionIndex,
    required this.entityTypeIndex,
    required this.entityId,
    required this.entityName,
    this.metadataJson = '{}',
    required this.timestamp,
  });

  ActivityAction get action => ActivityAction.values[actionIndex];
  EntityType get entityType => EntityType.values[entityTypeIndex];
  Map<String, dynamic> get metadata =>
      jsonDecode(metadataJson) as Map<String, dynamic>;

  static String encodeMetadata(Map<String, dynamic> m) => jsonEncode(m);

  // ── Sync serialisation ───────────────────────────────────
  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'userName': userName,
        'userAvatarColor': userAvatarColor,
        'actionIndex': actionIndex,
        'entityTypeIndex': entityTypeIndex,
        'entityId': entityId,
        'entityName': entityName,
        'metadataJson': metadataJson,
        'timestamp': timestamp.toIso8601String(),
      };

  static ActivityLog fromJson(Map<String, dynamic> j) => ActivityLog(
        id: j['id'] as String,
        userId: j['userId'] as String,
        userName: j['userName'] as String,
        userAvatarColor: j['userAvatarColor'] as String,
        actionIndex: j['actionIndex'] as int,
        entityTypeIndex: j['entityTypeIndex'] as int,
        entityId: j['entityId'] as String,
        entityName: j['entityName'] as String,
        metadataJson: j['metadataJson'] as String? ?? '{}',
        timestamp: DateTime.parse(j['timestamp'] as String),
      );
}
