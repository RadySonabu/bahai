import '../models/item.dart';

abstract class ItemRepository {
  Future<List<Item>> getAll();
  Future<List<Item>> getByRoomId(String roomId);
  Future<Item?> getById(String id);
  Future<void> save(Item item);
  Future<void> delete(String id);
  Future<void> deleteByRoomId(String roomId);
}
