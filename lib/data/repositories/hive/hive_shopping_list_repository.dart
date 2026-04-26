import 'package:hive_flutter/hive_flutter.dart';
import '../../models/shopping_list_item.dart';
import '../shopping_list_repository.dart';
import '../../../core/constants/app_constants.dart';

class HiveShoppingListRepository implements ShoppingListRepository {
  Box<ShoppingListItem> get _box =>
      Hive.box<ShoppingListItem>(AppConstants.shoppingListBox);

  @override
  Future<List<ShoppingListItem>> getAll() async {
    final list = _box.values.toList();
    list.sort((a, b) => a.addedAt.compareTo(b.addedAt));
    return list;
  }

  @override
  Future<void> save(ShoppingListItem item) async {
    await _box.put(item.id, item);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  @override
  Future<void> clear() async {
    await _box.clear();
  }
}
