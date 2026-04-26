import '../models/shopping_list_item.dart';

abstract class ShoppingListRepository {
  Future<List<ShoppingListItem>> getAll();
  Future<void> save(ShoppingListItem item);
  Future<void> delete(String id);
  Future<void> clear();
}
