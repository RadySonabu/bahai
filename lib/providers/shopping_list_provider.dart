import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/shopping_list_item.dart';
import '../data/models/activity_log.dart';
import '../services/activity_log_service.dart';
import 'repository_providers.dart';
import 'user_provider.dart';

const _uuid = Uuid();

class ShoppingListNotifier extends AsyncNotifier<List<ShoppingListItem>> {
  @override
  Future<List<ShoppingListItem>> build() => _fetch();

  Future<List<ShoppingListItem>> _fetch() =>
      ref.read(shoppingListRepositoryProvider).getAll();

  Future<void> addItem({
    required String itemName,
    String? itemId,
    int quantity = 1,
    String? note,
    ShoppingListSource source = ShoppingListSource.manual,
  }) async {
    final activeUser = ref.read(activeUserProvider);
    final entry = ShoppingListItem(
      id: _uuid.v4(),
      itemId: itemId,
      itemName: itemName,
      quantity: quantity,
      note: note,
      addedAt: DateTime.now(),
      addedByUserId: activeUser?.id ?? '',
      sourceIndex: source.index,
    );
    await ref.read(shoppingListRepositoryProvider).save(entry);
    state = AsyncData(await _fetch());
    await ActivityLogService().log(
      action: ActivityAction.shoppingListItemAdded,
      entityType: EntityType.shoppingList,
      entityId: entry.id,
      entityName: itemName,
    );
  }

  Future<void> toggleChecked(ShoppingListItem item) async {
    item.isChecked = !item.isChecked;
    await ref.read(shoppingListRepositoryProvider).save(item);
    state = AsyncData(await _fetch());
  }

  Future<void> updateItem(ShoppingListItem item) async {
    await ref.read(shoppingListRepositoryProvider).save(item);
    state = AsyncData(await _fetch());
  }

  Future<void> delete(String id) async {
    await ref.read(shoppingListRepositoryProvider).delete(id);
    state = AsyncData(await _fetch());
  }

  Future<void> clearChecked() async {
    final items = await _fetch();
    for (final item in items.where((i) => i.isChecked)) {
      await ref.read(shoppingListRepositoryProvider).delete(item.id);
    }
    state = AsyncData(await _fetch());
  }
}

final shoppingListProvider = AsyncNotifierProvider<ShoppingListNotifier,
    List<ShoppingListItem>>(ShoppingListNotifier.new);
