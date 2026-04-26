import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/room.dart';
import '../data/models/activity_log.dart';
import '../services/activity_log_service.dart';
import 'repository_providers.dart';
import 'item_provider.dart';

const _uuid = Uuid();

class RoomsNotifier extends AsyncNotifier<List<Room>> {
  @override
  Future<List<Room>> build() => _fetch();

  Future<List<Room>> _fetch() =>
      ref.read(roomRepositoryProvider).getAll();

  Future<void> add(String name, String floorId) async {
    final room = Room(
      id: _uuid.v4(),
      floorId: floorId,
      name: name,
      createdAt: DateTime.now(),
    );
    await ref.read(roomRepositoryProvider).save(room);
    state = AsyncData(await _fetch());
    await ActivityLogService().log(
      action: ActivityAction.added,
      entityType: EntityType.room,
      entityId: room.id,
      entityName: room.name,
    );
  }

  Future<void> saveRoom(Room room) async {
    await ref.read(roomRepositoryProvider).save(room);
    state = AsyncData(await _fetch());
  }

  Future<void> delete(String id) async {
    await ref.read(itemRepositoryProvider).deleteByRoomId(id);
    ref.invalidate(itemsProvider);
    await ref.read(roomRepositoryProvider).delete(id);
    state = AsyncData(await _fetch());
  }

  Future<void> deleteByFloor(String floorId) async {
    final rooms = await ref.read(roomRepositoryProvider).getByFloorId(floorId);
    for (final r in rooms) {
      await ref.read(itemRepositoryProvider).deleteByRoomId(r.id);
    }
    ref.invalidate(itemsProvider);
    await ref.read(roomRepositoryProvider).deleteByFloorId(floorId);
    state = AsyncData(await _fetch());
  }
}

final roomsProvider =
    AsyncNotifierProvider<RoomsNotifier, List<Room>>(RoomsNotifier.new);

// Derived: rooms for a specific floor.
// NOT autoDispose: this provider is watched by FloorsScreen while room-add/
// delete mutations fire on the same screen. autoDispose causes a Riverpod
// "dependent.isEmpty" assertion when the provider is disposed mid-rebuild.
final roomsByFloorProvider =
    Provider.family<AsyncValue<List<Room>>, String>((ref, floorId) {
  return ref.watch(roomsProvider).whenData(
        (rooms) => rooms.where((r) => r.floorId == floorId).toList(),
      );
});
