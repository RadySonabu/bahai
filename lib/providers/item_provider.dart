import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/app_constants.dart';
import '../data/models/activity_log.dart';
import '../data/models/item.dart';
import '../data/models/shopping_list_item.dart';
import '../services/notification_service.dart';
import '../services/activity_log_service.dart';
import 'repository_providers.dart';

const _uuid = Uuid();

class ItemsNotifier extends AsyncNotifier<List<Item>> {
  @override
  Future<List<Item>> build() => _fetch();

  Future<List<Item>> _fetch() =>
      ref.read(itemRepositoryProvider).getAll();

  Future<void> add({
    required String name,
    required String roomId,
    required List<String> tags,
    String? photoPath,
    List<String> assignedUserIds = const [],
  }) async {
    final now = DateTime.now();
    final item = Item(
      id: _uuid.v4(),
      roomId: roomId,
      name: name,
      tags: tags,
      photoPath: photoPath,
      createdAt: now,
      updatedAt: now,
      assignedUserIds: assignedUserIds,
    );
    await ref.read(itemRepositoryProvider).save(item);
    state = AsyncData(await _fetch());
  }

  Future<void> saveItem(Item item) async {
    item.updatedAt = DateTime.now();
    await ref.read(itemRepositoryProvider).save(item);
    state = AsyncData(await _fetch());
  }

  Future<void> delete(String id) async {
    await ref.read(itemRepositoryProvider).delete(id);
    state = AsyncData(await _fetch());
  }

  // ── Consumption ───────────────────────────────────────────

  /// Decreases [itemId]'s quantity by [amount] (minimum 0) and logs the
  /// action.  Returns the new quantity, or -1 if the item was not found.
  ///
  /// Callers should check [newQty == 0] to show an out-of-stock snackbar.
  Future<int> consume(String itemId, int amount) async {
    final all = await _fetch();
    Item? item;
    try {
      item = all.firstWhere((i) => i.id == itemId);
    } catch (_) {}
    if (item == null || item.quantity == null) return -1;

    final newQty = (item.quantity! - amount).clamp(0, item.quantity!);
    item.quantity = newQty;
    item.updatedAt = DateTime.now();
    await ref.read(itemRepositoryProvider).save(item);
    state = AsyncData(await _fetch());

    // Activity log
    await ActivityLogService().log(
      action: ActivityAction.consumed,
      entityType: EntityType.item,
      entityId: item.id,
      entityName: item.name,
      metadata: {'amount': amount, 'newQuantity': newQty},
    );

    // Auto-add to shopping list & notify when hitting zero
    if (newQty == 0) {
      await _autoAddToShoppingList(item);
      await NotificationService().showOutOfStock(
        itemId: item.id,
        itemName: item.name,
        roomName: '', // resolved by caller if needed
      );
    }

    return newQty;
  }

  /// Sets [itemId]'s quantity to [newQty] directly (used by Quick Restock and
  /// +1/−1 buttons on Item Detail).  Returns the saved quantity.
  Future<int> updateQuantity(String itemId, int newQty) async {
    final all = await _fetch();
    Item? item;
    try {
      item = all.firstWhere((i) => i.id == itemId);
    } catch (_) {}
    if (item == null) return -1;

    final clamped = newQty.clamp(0, 99999);
    item.quantity = clamped;
    item.updatedAt = DateTime.now();
    await ref.read(itemRepositoryProvider).save(item);
    state = AsyncData(await _fetch());

    await ActivityLogService().log(
      action: ActivityAction.edited,
      entityType: EntityType.item,
      entityId: item.id,
      entityName: item.name,
      metadata: {'field': 'quantity', 'newValue': clamped},
    );

    if (clamped == 0) {
      await _autoAddToShoppingList(item);
      await NotificationService().showOutOfStock(
        itemId: item.id,
        itemName: item.name,
        roomName: '',
      );
    }

    return clamped;
  }

  Future<void> _autoAddToShoppingList(Item item) async {
    try {
      final box = Hive.box(AppConstants.settingsBox);
      final userId = box.get(AppConstants.currentUserIdKey) as String?;
      if (userId == null) return;

      final repo = ref.read(shoppingListRepositoryProvider);
      final existing = await repo.getAll();
      // Only add once — skip if already listed and not yet checked off
      if (existing.any((s) => s.itemId == item.id && !s.isChecked)) return;

      final entry = ShoppingListItem(
        id: const Uuid().v4(),
        itemId: item.id,
        itemName: item.name,
        quantity: 1,
        addedAt: DateTime.now(),
        addedByUserId: userId,
        sourceIndex: 0, // autoQuantityZero
      );
      await repo.save(entry);
    } catch (_) {}
  }

}

final itemsProvider =
    AsyncNotifierProvider<ItemsNotifier, List<Item>>(ItemsNotifier.new);

// Derived: items for a specific room.
// NOT autoDispose: watched by RoomDetailScreen while item mutations fire
// on the same screen — autoDispose causes a Riverpod assertion mid-rebuild.
final itemsByRoomProvider =
    Provider.family<AsyncValue<List<Item>>, String>((ref, roomId) {
  return ref.watch(itemsProvider).whenData(
        (items) {
          final filtered = items.where((i) => i.roomId == roomId).toList();
          filtered.sort((a, b) => a.name.compareTo(b.name));
          return filtered;
        },
      );
});

// Recently added (top 10)
// autoDispose: freed when Home tab is not mounted.
final recentItemsProvider =
    Provider.autoDispose<AsyncValue<List<Item>>>((ref) {
  return ref.watch(itemsProvider).whenData(
        (items) => items.take(10).toList(),
      );
});
