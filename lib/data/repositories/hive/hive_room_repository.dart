import 'package:hive_flutter/hive_flutter.dart';
import '../../models/room.dart';
import '../room_repository.dart';
import '../../../core/constants/app_constants.dart';

class HiveRoomRepository implements RoomRepository {
  Box<Room> get _box => Hive.box<Room>(AppConstants.roomsBox);

  @override
  Future<List<Room>> getAll() async {
    return _box.values.toList();
  }

  @override
  Future<List<Room>> getByFloorId(String floorId) async {
    return _box.values.where((r) => r.floorId == floorId).toList();
  }

  @override
  Future<Room?> getById(String id) async {
    try {
      return _box.values.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(Room room) async {
    await _box.put(room.id, room);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  @override
  Future<void> deleteByFloorId(String floorId) async {
    final keys = _box.values
        .where((r) => r.floorId == floorId)
        .map((r) => r.id)
        .toList();
    await _box.deleteAll(keys);
  }
}
