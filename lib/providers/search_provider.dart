import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/floor.dart';
import '../data/models/item.dart';
import '../data/models/room.dart';
import 'floor_provider.dart';
import 'item_provider.dart';
import 'room_provider.dart';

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

/// When true the Search screen shows "Find Item" mode — results emphasise
/// last-known location (floor/room) over tags.
final findModeProvider = StateProvider<bool>((_) => false);

final searchResultsProvider =
    Provider.autoDispose<List<FloorSearchGroup>>((ref) {
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  // Always watch all providers unconditionally so the dependency set is
  // stable across rebuilds. Conditional ref.watch (watches inside an if-branch
  // or after an early return) causes the dependency set to change between
  // builds, which triggers a Riverpod _dependents.isEmpty assertion when an
  // autoDispose provider is disposed mid-rebuild.
  final floors = ref.watch(floorsProvider).valueOrNull ?? [];
  final rooms = ref.watch(roomsProvider).valueOrNull ?? [];
  final items = ref.watch(itemsProvider).valueOrNull ?? [];

  if (query.isEmpty) return [];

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

/// Find-mode results: items whose name or tag matches the query, but sorted by
/// updatedAt desc so the most-recently-seen items appear first.  Includes
/// denormalised room/floor data for display.
class FindResult {
  final Item item;
  final Room? room;
  final Floor? floor;
  FindResult({required this.item, this.room, this.floor});
}

final findResultsProvider = Provider.autoDispose<List<FindResult>>((ref) {
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  // Always watch unconditionally — same reason as searchResultsProvider above.
  final floors = ref.watch(floorsProvider).valueOrNull ?? [];
  final rooms = ref.watch(roomsProvider).valueOrNull ?? [];
  final items = ref.watch(itemsProvider).valueOrNull ?? [];

  if (query.isEmpty) return [];

  final matched = items.where((item) {
    return item.name.toLowerCase().contains(query) ||
        item.tags.any((t) => t.toLowerCase().contains(query));
  }).toList()
    ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  return matched.map((item) {
    final room = _find(rooms, item.roomId);
    final floor = room != null ? _find(floors, room.floorId) : null;
    return FindResult(item: item, room: room, floor: floor);
  }).toList();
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
