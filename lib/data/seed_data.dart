import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import 'models/floor.dart';
import 'models/room.dart';
import 'models/item.dart';
import 'models/hierarchy_level.dart';
import '../core/constants/app_constants.dart';

class SeedData {
  static const _uuid = Uuid();

  static Future<void> initIfNeeded() async {
    final settings = Hive.box(AppConstants.settingsBox);
    if (settings.get(AppConstants.seedDataKey, defaultValue: false)) return;

    await _seedHierarchyLevels();
    await _seedFloorsRoomsItems();

    await settings.put(AppConstants.seedDataKey, true);
  }

  static Future<void> _seedHierarchyLevels() async {
    final box = Hive.box<HierarchyLevel>(AppConstants.hierarchyBox);
    if (box.isNotEmpty) return;

    final levels = [
      HierarchyLevel(
        id: 'level_floor',
        name: 'Floor',
        order: 1,
        isActive: true,
        isLocked: true,
      ),
      HierarchyLevel(
        id: 'level_room',
        name: 'Room',
        order: 2,
        isActive: true,
        isLocked: true,
      ),
      HierarchyLevel(
        id: 'level_zone',
        name: 'Furniture / Zone',
        order: 3,
        isActive: false,
        isLocked: false,
      ),
      HierarchyLevel(
        id: 'level_shelf',
        name: 'Shelf / Drawer',
        order: 4,
        isActive: false,
        isLocked: false,
      ),
    ];
    for (final l in levels) {
      await box.put(l.id, l);
    }
  }

  static Future<void> _seedFloorsRoomsItems() async {
    final floorBox = Hive.box<Floor>(AppConstants.floorsBox);
    if (floorBox.isNotEmpty) return;

    final now = DateTime.now();

    // Floor
    final floorId = _uuid.v4();
    final floor = Floor(
      id: floorId,
      name: 'Ground Floor',
      order: 1,
      createdAt: now,
    );
    await floorBox.put(floor.id, floor);

    // Rooms
    final roomBox = Hive.box<Room>(AppConstants.roomsBox);
    final livingRoomId = _uuid.v4();
    final kitchenId = _uuid.v4();
    final bedroomId = _uuid.v4();

    final rooms = [
      Room(id: livingRoomId, floorId: floorId, name: 'Living Room', createdAt: now),
      Room(id: kitchenId, floorId: floorId, name: 'Kitchen', createdAt: now),
      Room(id: bedroomId, floorId: floorId, name: 'Bedroom', createdAt: now),
    ];
    for (final r in rooms) {
      await roomBox.put(r.id, r);
    }

    // Items
    final itemBox = Hive.box<Item>(AppConstants.itemsBox);
    final seedItems = [
      Item(
        id: _uuid.v4(),
        roomId: kitchenId,
        name: 'Rice Cooker',
        tags: ['appliance', 'counter'],
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now.subtract(const Duration(days: 5)),
      ),
      Item(
        id: _uuid.v4(),
        roomId: kitchenId,
        name: 'Microwave',
        tags: ['appliance', 'counter'],
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(days: 4)),
      ),
      Item(
        id: _uuid.v4(),
        roomId: livingRoomId,
        name: 'Smart TV',
        tags: ['electronics', 'entertainment'],
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 3)),
      ),
      Item(
        id: _uuid.v4(),
        roomId: livingRoomId,
        name: 'Sofa',
        tags: ['furniture'],
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(days: 2)),
      ),
      Item(
        id: _uuid.v4(),
        roomId: bedroomId,
        name: 'Wardrobe',
        tags: ['furniture', 'storage'],
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
    for (final i in seedItems) {
      await itemBox.put(i.id, i);
    }
  }
}
