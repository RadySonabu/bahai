import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/floor.dart';
import '../data/models/room.dart';
import '../data/models/item.dart';
import 'floor_provider.dart';
import 'room_provider.dart';
import 'item_provider.dart';

class RoomSearchGroup {
  final Room room;
  final List<Item> items;
  RoomSearchGroup({required this.room, required this.items});
}

class FloorSearchGroup {
  final Floor floor;
  final List<RoomSearchGroup> rooms;
  FloorSearchGroup({required this.floor, required this.rooms});
}

final searchQueryProvider = StateProvider<String>((_) => '');

final searchResultsProvider =
    Provider.autoDispose<List<FloorSearchGroup>>((ref) {
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  if (query.isEmpty) return [];

  final floors = ref.watch(floorsProvider).valueOrNull ?? [];
  final rooms = ref.watch(roomsProvider).valueOrNull ?? [];
  final items = ref.watch(itemsProvider).valueOrNull ?? [];

  final matched = items.where((item) {
    return item.name.toLowerCase().contains(query) ||
        item.tags.any((t) => t.toLowerCase().contains(query));
  }).toList();

  final Map<String, Map<String, List<Item>>> grouped = {};
  for (final item in matched) {
    final room = _find(rooms, item.roomId);
    if (room == null) continue;
    final floor = _find(floors, room.floorId);
    if (floor == null) continue;
    grouped.putIfAbsent(floor.id, () => {});
    grouped[floor.id]!.putIfAbsent(room.id, () => []);
    grouped[floor.id]![room.id]!.add(item);
  }

  final result = <FloorSearchGroup>[];
  for (final floorEntry in grouped.entries) {
    final floor = _find(floors, floorEntry.key);
    if (floor == null) continue;
    final roomGroups = <RoomSearchGroup>[];
    for (final roomEntry in floorEntry.value.entries) {
      final room = _find(rooms, roomEntry.key);
      if (room == null) continue;
      roomGroups.add(RoomSearchGroup(room: room, items: roomEntry.value));
    }
    result.add(FloorSearchGroup(floor: floor, rooms: roomGroups));
  }
  return result;
});

T? _find<T>(List<T> list, String id) {
  try {
    if (T == Floor) {
      return (list as List<Floor>).firstWhere((e) => e.id == id) as T;
    } else if (T == Room) {
      return (list as List<Room>).firstWhere((e) => e.id == id) as T;
    }
    return null;
  } catch (_) {
    return null;
  }
}
