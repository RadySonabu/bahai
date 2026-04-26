import 'package:hive/hive.dart';

part 'room.g.dart';

@HiveType(typeId: 2)
class Room extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String floorId;

  @HiveField(2)
  String name;

  @HiveField(3)
  DateTime createdAt;

  @HiveField(4, defaultValue: null)
  DateTime? updatedAt;

  @HiveField(5, defaultValue: null)
  DateTime? lastSyncedAt;

  @HiveField(6, defaultValue: null)
  String? deviceOriginId;

  Room({
    required this.id,
    required this.floorId,
    required this.name,
    required this.createdAt,
    this.updatedAt,
    this.lastSyncedAt,
    this.deviceOriginId,
  });

  // ── Sync serialisation ───────────────────────────────────
  Map<String, dynamic> toJson() => {
        'id': id,
        'floorId': floorId,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': (updatedAt ?? createdAt).toIso8601String(),
        'lastSyncedAt': lastSyncedAt?.toIso8601String(),
        'deviceOriginId': deviceOriginId,
      };

  static Room fromJson(Map<String, dynamic> j) => Room(
        id: j['id'] as String,
        floorId: j['floorId'] as String,
        name: j['name'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: j['updatedAt'] != null
            ? DateTime.parse(j['updatedAt'] as String)
            : null,
        lastSyncedAt: j['lastSyncedAt'] != null
            ? DateTime.parse(j['lastSyncedAt'] as String)
            : null,
        deviceOriginId: j['deviceOriginId'] as String?,
      );
}
