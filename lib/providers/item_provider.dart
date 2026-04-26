import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/item.dart';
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
