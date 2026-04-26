import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/lending_entry.dart';
import '../data/models/activity_log.dart';
import '../services/activity_log_service.dart';
import '../services/notification_service.dart';
import 'repository_providers.dart';
import 'user_provider.dart';

const _uuid = Uuid();

class LendingNotifier extends AsyncNotifier<List<LendingEntry>> {
  @override
  Future<List<LendingEntry>> build() => _fetch();

  Future<List<LendingEntry>> _fetch() =>
      ref.read(lendingRepositoryProvider).getAll();

  Future<void> add({
    required String itemName,
    String? itemId,
    required String borrowerName,
    String? borrowerContact,
    required DateTime lentDate,
    DateTime? dueDate,
    String? photoPath,
    String? note,
  }) async {
    final activeUser = ref.read(activeUserProvider);
    final entry = LendingEntry(
      id: _uuid.v4(),
      itemId: itemId,
      itemName: itemName,
      borrowerName: borrowerName,
      borrowerContact: borrowerContact,
      lentDate: lentDate,
      dueDate: dueDate,
      photoPath: photoPath,
      note: note,
      lentByUserId: activeUser?.id ?? '',
    );
    await ref.read(lendingRepositoryProvider).save(entry);
    if (dueDate != null) {
      await NotificationService().scheduleLending(
        lendingId: entry.id,
        itemName: itemName,
        borrowerName: borrowerName,
        dueDate: dueDate,
      );
    }
    state = AsyncData(await _fetch());
    await ActivityLogService().log(
      action: ActivityAction.itemLentOut,
      entityType: EntityType.lending,
      entityId: entry.id,
      entityName: '$itemName → $borrowerName',
    );
  }

  Future<void> markReturned(LendingEntry entry) async {
    entry
      ..isReturned = true
      ..returnedDate = DateTime.now();
    await ref.read(lendingRepositoryProvider).save(entry);
    await NotificationService().cancelLending(entry.id);
    state = AsyncData(await _fetch());
    await ActivityLogService().log(
      action: ActivityAction.itemReturned,
      entityType: EntityType.lending,
      entityId: entry.id,
      entityName: '${entry.itemName} returned by ${entry.borrowerName}',
    );
  }

  Future<void> delete(String id) async {
    await NotificationService().cancelLending(id);
    await ref.read(lendingRepositoryProvider).delete(id);
    state = AsyncData(await _fetch());
  }
}

final lendingProvider = AsyncNotifierProvider<LendingNotifier,
    List<LendingEntry>>(LendingNotifier.new);
