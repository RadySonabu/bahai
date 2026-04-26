import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/floor.dart';
import '../data/models/activity_log.dart';
import '../services/activity_log_service.dart';
import 'repository_providers.dart';

const _uuid = Uuid();

class FloorsNotifier extends AsyncNotifier<List<Floor>> {
  @override
  Future<List<Floor>> build() => _fetch();

  Future<List<Floor>> _fetch() =>
      ref.read(floorRepositoryProvider).getAll();

  Future<void> add(String name) async {
    final floors = state.valueOrNull ?? [];
    final maxOrder = floors.isEmpty ? 0 : floors.map((f) => f.order).reduce((a, b) => a > b ? a : b);
    final floor = Floor(
      id: _uuid.v4(),
      name: name,
      order: maxOrder + 1,
      createdAt: DateTime.now(),
    );
    await ref.read(floorRepositoryProvider).save(floor);
    state = AsyncData(await _fetch());
    await ActivityLogService().log(
      action: ActivityAction.added,
      entityType: EntityType.floor,
      entityId: floor.id,
      entityName: floor.name,
    );
  }

  Future<void> saveFloor(Floor floor) async {
    await ref.read(floorRepositoryProvider).save(floor);
    state = AsyncData(await _fetch());
  }

  Future<void> updateName(String id, String name) async {
    final repo = ref.read(floorRepositoryProvider);
    final floor = await repo.getById(id);
    if (floor == null) return;
    floor.name = name;
    await repo.save(floor);
    state = AsyncData(await _fetch());
  }

  Future<void> delete(String id) async {
    // Cascade-delete rooms & items via room provider
    await ref.read(floorRepositoryProvider).delete(id);
    state = AsyncData(await _fetch());
  }

  Future<void> setFloorCount(int count) async {
    final repo = ref.read(floorRepositoryProvider);
    final current = await _fetch();

    if (count < 1) return;

    if (count > current.length) {
      // Add floors
      int nextOrder = current.isEmpty
          ? 1
          : current.map((f) => f.order).reduce((a, b) => a > b ? a : b) + 1;
      for (int i = current.length; i < count; i++) {
        final floor = Floor(
          id: _uuid.v4(),
          name: 'Floor $nextOrder',
          order: nextOrder,
          createdAt: DateTime.now(),
        );
        await repo.save(floor);
        nextOrder++;
      }
    } else if (count < current.length) {
      // Remove highest-order floors down to count
      final sorted = List<Floor>.from(current)
        ..sort((a, b) => b.order.compareTo(a.order));
      for (int i = 0; i < current.length - count; i++) {
        await repo.delete(sorted[i].id);
      }
    }

    state = AsyncData(await _fetch());
  }
}

final floorsProvider =
    AsyncNotifierProvider<FloorsNotifier, List<Floor>>(FloorsNotifier.new);
