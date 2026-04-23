import 'package:hive_flutter/hive_flutter.dart';
import '../../models/item.dart';
import '../item_repository.dart';
import '../../../core/constants/app_constants.dart';

class HiveItemRepository implements ItemRepository {
  Box<Item> get _box => Hive.box<Item>(AppConstants.itemsBox);

  @override
  Future<List<Item>> getAll() async {
    final list = _box.values.toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<List<Item>> getByRoomId(String roomId) async {
    final list = _box.values.where((i) => i.roomId == roomId).toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  @override
  Future<Item?> getById(String id) async {
    try {
      return _box.values.firstWhere((i) => i.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(Item item) async {
    await _box.put(item.id, item);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  @override
  Future<void> deleteByRoomId(String roomId) async {
    final keys = _box.values
        .where((i) => i.roomId == roomId)
        .map((i) => i.id)
        .toList();
    await _box.deleteAll(keys);
  }
}
