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
}

enum EntityType { item, room, floor, member, setting, shoppingList, lending, movingSession }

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
}
