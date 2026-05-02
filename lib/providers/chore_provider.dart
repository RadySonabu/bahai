import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/app_constants.dart';
import '../data/models/chore_definition.dart';
import '../data/models/chore_completion.dart';
import '../data/models/chore_score.dart';
import '../data/models/activity_log.dart';
import '../data/repositories/chore_repository.dart';
import '../services/chore_service.dart';
import '../services/activity_log_service.dart';
import '../services/notification_service.dart';
import 'user_provider.dart';

const _uuid = Uuid();
final _repo = ChoreRepository.instance;

// ── Chore Definitions ──────────────────────────────────────────────────────

class ChoresNotifier extends AsyncNotifier<List<ChoreDefinition>> {
  @override
  Future<List<ChoreDefinition>> build() => _repo.getAllChores();

  Future<void> add({
    required String name,
    String? description,
    String? floorId,
    String? roomId,
    required ChoreRecurrence recurrenceType,
    int pointValue = 1,
    required ChoreAssignmentMode assignmentMode,
    String? fixedAssigneeId,
    List<String> eligibleUserIds = const [],
    required DateTime nextDueAt,
  }) async {
    final now = DateTime.now();
    final userId = _currentUserId();
    if (userId == null) return;

    // Build initial rotation queue
    final queue = assignmentMode == ChoreAssignmentMode.fairRotation
        ? List<String>.from(eligibleUserIds)
        : <String>[];

    final chore = ChoreDefinition(
      id: _uuid.v4(),
      name: name,
      description: description,
      floorId: floorId,
      roomId: roomId,
      recurrenceType: recurrenceType,
      pointValue: pointValue,
      assignmentMode: assignmentMode,
      fixedAssigneeId: fixedAssigneeId,
      eligibleUserIds: eligibleUserIds,
      rotationQueue: queue,
      currentAssigneeId: switch (assignmentMode) {
        ChoreAssignmentMode.fairRotation =>
          queue.isNotEmpty ? queue.first : null,
        ChoreAssignmentMode.fixed => fixedAssigneeId,
        ChoreAssignmentMode.manual => null,
      },
      nextDueAt: nextDueAt,
      createdByUserId: userId,
      createdAt: now,
      updatedAt: now,
    );

    await _repo.saveChore(chore);
    await ActivityLogService().log(
      action: ActivityAction.choreCreated,
      entityType: EntityType.chore,
      entityId: chore.id,
      entityName: chore.name,
      metadata: {},
    );

    // Schedule notification
    await NotificationService().scheduleChore(
      choreId: chore.id,
      choreName: chore.name,
      assigneeId: chore.currentAssigneeId ?? '',
      dueAt: chore.nextDueAt,
    );

    state = AsyncData(await _repo.getAllChores());
  }

  Future<void> save(ChoreDefinition chore) async {
    chore.updatedAt = DateTime.now();
    await _repo.saveChore(chore);
    state = AsyncData(await _repo.getAllChores());
  }

  Future<void> delete(String id) async {
    await _repo.deleteChore(id);
    await NotificationService().cancelChore(id);
    state = AsyncData(await _repo.getAllChores());
  }

  Future<ChoreCompletion?> complete(String choreId) async {
    final completion =
        await ChoreService.instance.completeAsCurrentUser(choreId);
    if (completion != null) {
      state = AsyncData(await _repo.getAllChores());
      ref.invalidate(choreScoresProvider);
    }
    return completion;
  }

  Future<void> reassign(
      String choreId, String newUserId, String newUserName) async {
    await ChoreService.instance.reassign(choreId, newUserId, newUserName);
    state = AsyncData(await _repo.getAllChores());
  }

  Future<void> claim(String choreId) async {
    await ChoreService.instance.claimAsCurrentUser(choreId);
    state = AsyncData(await _repo.getAllChores());
  }

  String? _currentUserId() {
    try {
      return Hive.box(AppConstants.settingsBox)
          .get(AppConstants.currentUserIdKey) as String?;
    } catch (_) {
      return null;
    }
  }
}

final choresProvider =
    AsyncNotifierProvider<ChoresNotifier, List<ChoreDefinition>>(
        ChoresNotifier.new);

// ── Derived providers ──────────────────────────────────────────────────────

/// Chores due today or overdue, sorted by nextDueAt ascending.
final choresDueTodayProvider =
    Provider<AsyncValue<List<ChoreDefinition>>>((ref) {
  return ref.watch(choresProvider).whenData((chores) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return chores.where((c) {
      final due =
          DateTime(c.nextDueAt.year, c.nextDueAt.month, c.nextDueAt.day);
      return !due.isAfter(today);
    }).toList();
  });
});

/// Count of chores due today for the current user.
final myChoresDueTodayCountProvider = Provider<int>((ref) {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return 0;
  final chores =
      ref.watch(choresDueTodayProvider).valueOrNull ?? [];
  return chores.where((c) => c.currentAssigneeId == userId).length;
});

// ── Completions ────────────────────────────────────────────────────────────

final choreCompletionsProvider =
    FutureProvider.family<List<ChoreCompletion>, String>((ref, choreId) {
  return _repo.getCompletionsForChore(choreId);
});

// ── Scores / Leaderboard ───────────────────────────────────────────────────

final choreScoresProvider = FutureProvider<List<ChoreScore>>((ref) {
  return _repo.getAllScores();
});
