import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/moving_session.dart';
import '../data/models/moving_item.dart';
import '../data/models/activity_log.dart';
import '../services/activity_log_service.dart';
import 'repository_providers.dart';
import 'user_provider.dart';

const _uuid = Uuid();

class MovingSessionNotifier extends AsyncNotifier<MovingSession?> {
  @override
  Future<MovingSession?> build() =>
      ref.read(movingRepositoryProvider).getActiveSession();

  Future<void> startSession(String name) async {
    final session = MovingSession(
      id: _uuid.v4(),
      name: name,
      createdAt: DateTime.now(),
    );
    await ref.read(movingRepositoryProvider).saveSession(session);
    state = AsyncData(session);
    await ActivityLogService().log(
      action: ActivityAction.movingSessionStarted,
      entityType: EntityType.movingSession,
      entityId: session.id,
      entityName: name,
    );
  }

  Future<void> endSession() async {
    final session = state.valueOrNull;
    if (session == null) return;
    session
      ..isActive = false
      ..completedAt = DateTime.now();
    await ref.read(movingRepositoryProvider).saveSession(session);
    await ref
        .read(movingRepositoryProvider)
        .deleteMovingItemsBySession(session.id);
    state = const AsyncData(null);
    ref.invalidate(movingItemsProvider);
    await ActivityLogService().log(
      action: ActivityAction.movingSessionEnded,
      entityType: EntityType.movingSession,
      entityId: session.id,
      entityName: session.name,
    );
  }
}

final movingSessionProvider =
    AsyncNotifierProvider<MovingSessionNotifier, MovingSession?>(
        MovingSessionNotifier.new);

class MovingItemsNotifier extends AsyncNotifier<List<MovingItem>> {
  @override
  Future<List<MovingItem>> build() async {
    final session = await ref.watch(movingSessionProvider.future);
    if (session == null) return [];
    return ref
        .read(movingRepositoryProvider)
        .getItemsBySession(session.id);
  }

  Future<void> addItems(List<MovingItem> items) async {
    for (final item in items) {
      await ref.read(movingRepositoryProvider).saveMovingItem(item);
    }
    ref.invalidateSelf();
  }

  Future<void> packItem(MovingItem item,
      {String? boxName, String? destinationRoom}) async {
    final activeUser = ref.read(activeUserProvider);
    item
      ..isPacked = true
      ..packedAt = DateTime.now()
      ..packedByUserId = activeUser?.id
      ..boxName = boxName ?? item.boxName
      ..destinationRoom = destinationRoom ?? item.destinationRoom;
    await ref.read(movingRepositoryProvider).saveMovingItem(item);
    ref.invalidateSelf();
    await ActivityLogService().log(
      action: ActivityAction.itemPacked,
      entityType: EntityType.movingSession,
      entityId: item.id,
      entityName: item.itemName,
    );
  }

  Future<void> updateItem(MovingItem item) async {
    await ref.read(movingRepositoryProvider).saveMovingItem(item);
    ref.invalidateSelf();
  }

  Future<void> removeItem(String id) async {
    await ref.read(movingRepositoryProvider).deleteMovingItem(id);
    ref.invalidateSelf();
  }
}

final movingItemsProvider =
    AsyncNotifierProvider<MovingItemsNotifier, List<MovingItem>>(
        MovingItemsNotifier.new);
