import '../models/room.dart';

abstract class RoomRepository {
  Future<List<Room>> getAll();
  Future<List<Room>> getByFloorId(String floorId);
  Future<Room?> getById(String id);
  Future<void> save(Room room);
  Future<void> delete(String id);
  Future<void> deleteByFloorId(String floorId);
}
