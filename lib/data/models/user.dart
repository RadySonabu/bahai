import 'package:hive/hive.dart';
part 'user.g.dart';

enum UserRole { admin, member, viewer }

@HiveType(typeId: 4)
class User extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String? email;

  @HiveField(3)
  DateTime createdAt;

  @HiveField(4)
  String avatarColor;

  @HiveField(5)
  int roleIndex;

  @HiveField(6)
  String? passwordHash;

  @HiveField(7, defaultValue: null)
  DateTime? updatedAt;

  @HiveField(8, defaultValue: null)
  DateTime? lastSyncedAt;

  @HiveField(9, defaultValue: null)
  String? deviceOriginId;

  User({
    required this.id,
    required this.name,
    this.email,
    required this.createdAt,
    required this.avatarColor,
    required this.roleIndex,
    this.passwordHash,
    this.updatedAt,
    this.lastSyncedAt,
    this.deviceOriginId,
  });

  UserRole get role => UserRole.values[roleIndex];
  set role(UserRole r) => roleIndex = r.index;

  // ── Sync serialisation ───────────────────────────────────
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': (updatedAt ?? createdAt).toIso8601String(),
        'avatarColor': avatarColor,
        'roleIndex': roleIndex,
        'lastSyncedAt': lastSyncedAt?.toIso8601String(),
        'deviceOriginId': deviceOriginId,
        // passwordHash deliberately excluded from sync
      };

  static User fromJson(Map<String, dynamic> j) => User(
        id: j['id'] as String,
        name: j['name'] as String,
        email: j['email'] as String?,
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: j['updatedAt'] != null
            ? DateTime.parse(j['updatedAt'] as String)
            : null,
        avatarColor: j['avatarColor'] as String,
        roleIndex: j['roleIndex'] as int,
        lastSyncedAt: j['lastSyncedAt'] != null
            ? DateTime.parse(j['lastSyncedAt'] as String)
            : null,
        deviceOriginId: j['deviceOriginId'] as String?,
      );
}
