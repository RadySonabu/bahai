import '../models/floor.dart';

abstract class FloorRepository {
  Future<List<Floor>> getAll();
  Future<Floor?> getById(String id);
  Future<void> save(Floor floor);
  Future<void> delete(String id);
  Future<void> saveAll(List<Floor> floors);
}
