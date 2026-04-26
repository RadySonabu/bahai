import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import 'models/activity_log.dart';
import 'models/item.dart';
import 'models/room.dart';
import 'models/user.dart';
import '../core/constants/app_constants.dart';

class SeedData {
  static const _uuid = Uuid();

  /// Called from onboarding completion. Floors are already created by onboarding.
  /// Seeds: sample member user, items with assignments, activity logs.
  static Future<void> seedAfterOnboarding({
    required String adminId,
    required String adminName,
    required String adminColor,
    required List<String> floorIds,
  }) async {
    if (floorIds.isEmpty) return;

    final now = DateTime.now();
    final firstFloorId = floorIds[0];

    // ── Seed sample rooms if none exist ─────────────────────
    final roomBox = Hive.box<Room>(AppConstants.roomsBox);
    if (roomBox.isEmpty) {
      final livingRoomId = _uuid.v4();
      final kitchenId = _uuid.v4();
      final bedroomId = _uuid.v4();
      final rooms = [
        Room(id: livingRoomId, floorId: firstFloorId, name: 'Living Room', createdAt: now),
        Room(id: kitchenId, floorId: firstFloorId, name: 'Kitchen', createdAt: now),
        Room(id: bedroomId, floorId: firstFloorId, name: 'Bedroom', createdAt: now),
      ];
      for (final r in rooms) {
        await roomBox.put(r.id, r);
      }

      // ── Seed sample member user ──────────────────────────
      final memberId = _uuid.v4();
      const memberColor = '#1E88E5';
      final member = User(
        id: memberId,
        name: 'Alex',
        createdAt: now.subtract(const Duration(days: 10)),
        avatarColor: memberColor,
        roleIndex: UserRole.member.index,
      );
      final usersBox = Hive.box<User>(AppConstants.usersBox);
      await usersBox.put(member.id, member);

      // ── Seed items with assigned user IDs ────────────────
      final itemBox = Hive.box<Item>(AppConstants.itemsBox);
      final kitchenRoom = rooms[1];
      final livingRoom = rooms[0];
      final bedroom = rooms[2];

      final seedItems = [
        Item(
          id: _uuid.v4(),
          roomId: kitchenRoom.id,
          name: 'Rice Cooker',
          tags: ['appliance', 'counter'],
          createdAt: now.subtract(const Duration(days: 5)),
          updatedAt: now.subtract(const Duration(days: 5)),
          assignedUserIds: [adminId],
        ),
        Item(
          id: _uuid.v4(),
          roomId: kitchenRoom.id,
          name: 'Microwave',
          tags: ['appliance', 'counter'],
          createdAt: now.subtract(const Duration(days: 4)),
          updatedAt: now.subtract(const Duration(days: 4)),
          assignedUserIds: [memberId],
        ),
        Item(
          id: _uuid.v4(),
          roomId: livingRoom.id,
          name: 'Smart TV',
          tags: ['electronics', 'entertainment'],
          createdAt: now.subtract(const Duration(days: 3)),
          updatedAt: now.subtract(const Duration(days: 3)),
          assignedUserIds: [adminId, memberId],
        ),
        Item(
          id: _uuid.v4(),
          roomId: livingRoom.id,
          name: 'Sofa',
          tags: ['furniture'],
          createdAt: now.subtract(const Duration(days: 2)),
          updatedAt: now.subtract(const Duration(days: 2)),
          assignedUserIds: [],
        ),
        Item(
          id: _uuid.v4(),
          roomId: bedroom.id,
          name: 'Wardrobe',
          tags: ['furniture', 'storage'],
          createdAt: now.subtract(const Duration(days: 1)),
          updatedAt: now.subtract(const Duration(days: 1)),
          assignedUserIds: [adminId],
        ),
      ];
      for (final i in seedItems) {
        await itemBox.put(i.id, i);
      }

      // ── Seed activity log entries ────────────────────────
      final logBox = Hive.box<ActivityLog>(AppConstants.activityLogBox);
      final logEntries = [
        ActivityLog(
          id: _uuid.v4(),
          userId: memberId,
          userName: 'Alex',
          userAvatarColor: memberColor,
          actionIndex: ActivityAction.added.index,
          entityTypeIndex: EntityType.item.index,
          entityId: seedItems[1].id,
          entityName: 'Microwave',
          timestamp: now.subtract(const Duration(days: 4)),
        ),
        ActivityLog(
          id: _uuid.v4(),
          userId: adminId,
          userName: adminName,
          userAvatarColor: adminColor,
          actionIndex: ActivityAction.added.index,
          entityTypeIndex: EntityType.item.index,
          entityId: seedItems[0].id,
          entityName: 'Rice Cooker',
          timestamp: now.subtract(const Duration(days: 5)),
        ),
        ActivityLog(
          id: _uuid.v4(),
          userId: adminId,
          userName: adminName,
          userAvatarColor: adminColor,
          actionIndex: ActivityAction.memberAdded.index,
          entityTypeIndex: EntityType.member.index,
          entityId: memberId,
          entityName: 'Alex',
          timestamp: now.subtract(const Duration(days: 10)),
        ),
        ActivityLog(
          id: _uuid.v4(),
          userId: adminId,
          userName: adminName,
          userAvatarColor: adminColor,
          actionIndex: ActivityAction.added.index,
          entityTypeIndex: EntityType.room.index,
          entityId: kitchenRoom.id,
          entityName: 'Kitchen',
          timestamp: now.subtract(const Duration(days: 11)),
        ),
        ActivityLog(
          id: _uuid.v4(),
          userId: adminId,
          userName: adminName,
          userAvatarColor: adminColor,
          actionIndex: ActivityAction.added.index,
          entityTypeIndex: EntityType.floor.index,
          entityId: firstFloorId,
          entityName: 'Ground Floor',
          timestamp: now.subtract(const Duration(days: 12)),
        ),
      ];
      for (final l in logEntries) {
        await logBox.put(l.id, l);
      }
    }
  }
}
