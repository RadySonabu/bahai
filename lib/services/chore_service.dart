import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/app_constants.dart';
import '../data/models/chore_definition.dart';
import '../data/models/chore_completion.dart';
import '../data/models/chore_score.dart';
import '../data/models/activity_log.dart';
import '../data/models/user.dart';
import '../data/repositories/chore_repository.dart';
import '../services/activity_log_service.dart';
import '../services/notification_service.dart';

const _uuid = Uuid();

class ChoreService {
  ChoreService._();
  static final ChoreService instance = ChoreService._();

  final _repo = ChoreRepository.instance;

  // ── Complete a chore ──────────────────────────────────────

  /// Marks [choreId] as completed by [userId]/[userName].
  /// Returns the [ChoreCompletion] record created, or null if not found.
  /// Also handles: rotation advance, score update, streak check, activity log,
  /// notification reschedule.
  Future<ChoreCompletion?> complete(
    String choreId,
    String userId,
    String userName,
  ) async {
    final chore = await _repo.getChoreById(choreId);
    if (chore == null) return null;

    final now = DateTime.now();
    final wasOnTime = !chore.isOverdue;

    // 1. Create completion record
    final completion = ChoreCompletion(
      id: _uuid.v4(),
      choreId: choreId,
      completedByUserId: userId,
      completedByUserName: userName,
      completedAt: now,
      pointsEarned: chore.pointValue,
      wasOnTime: wasOnTime,
    );
    await _repo.saveCompletion(completion);

    // 2. Advance rotation & update chore
    chore.lastCompletedAt = now;
    chore.nextDueAt =
        ChoreDefinition.computeNextDueAt(now, chore.recurrenceType);

    if (chore.assignmentMode == ChoreAssignmentMode.fairRotation &&
        chore.rotationQueue.isNotEmpty) {
      // Move completer to end of queue
      chore.rotationQueue.remove(userId);
      chore.rotationQueue.add(userId);
      // Next assignee = first in queue
      chore.currentAssigneeId = chore.rotationQueue.first;
    }
    chore.updatedAt = now;
    await _repo.saveChore(chore);

    // 3. Update score + streak
    final milestoneHit = await _updateScore(userId, chore.pointValue, now);

    // 4. Activity Log
    await ActivityLogService().log(
      action: ActivityAction.choreCompleted,
      entityType: EntityType.chore,
      entityId: choreId,
      entityName: chore.name,
      metadata: {
        'points': chore.pointValue,
        'wasOnTime': wasOnTime,
        'completedBy': userName,
      },
    );

    // 5. Reschedule notification
    await NotificationService().scheduleChore(
      choreId: choreId,
      choreName: chore.name,
      assigneeId: chore.currentAssigneeId ?? '',
      dueAt: chore.nextDueAt,
    );

    // Return milestone number if hit (caller shows celebration)
    return completion;
  }

  /// Returns the streak milestone hit, or null if none.
  Future<int?> checkMilestone(String userId) async {
    final score = await _repo.getScoreForUser(userId);
    if (score == null) return null;
    if (streakMilestones.containsKey(score.currentStreak)) {
      return score.currentStreak;
    }
    return null;
  }

  Future<int?> _updateScore(
      String userId, int points, DateTime completedAt) async {
    final score = await _repo.getOrCreateScore(userId);
    final now = completedAt;
    final today = DateTime(now.year, now.month, now.day);

    // Reset weekly/monthly counters if needed
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final monthStart = DateTime(today.year, today.month, 1);

    if (score.lastCompletedAt != null) {
      final lastDate = DateTime(score.lastCompletedAt!.year,
          score.lastCompletedAt!.month, score.lastCompletedAt!.day);

      // Reset weekly counter at week boundary
      final lastWeekStart =
          lastDate.subtract(Duration(days: lastDate.weekday - 1));
      if (lastWeekStart.isBefore(weekStart)) {
        score.completedThisWeek = 0;
      }

      // Reset monthly counter at month boundary
      final lastMonthStart =
          DateTime(lastDate.year, lastDate.month, 1);
      if (lastMonthStart.isBefore(monthStart)) {
        score.completedThisMonth = 0;
      }

      // Streak logic
      final daysDiff = today.difference(lastDate).inDays;
      if (daysDiff == 0) {
        // Same day — streak unchanged, just add points
      } else if (daysDiff == 1) {
        // Consecutive — increment
        score.currentStreak += 1;
        if (score.currentStreak > score.longestStreak) {
          score.longestStreak = score.currentStreak;
        }
      } else {
        // Missed day(s) — reset
        score.currentStreak = 1;
      }
    } else {
      // First ever completion
      score.currentStreak = 1;
      score.longestStreak = 1;
    }

    score.totalPoints += points;
    score.completedThisWeek += points;
    score.completedThisMonth += points;
    score.lastCompletedAt = completedAt;
    await _repo.saveScore(score);

    // Check for milestone
    if (streakMilestones.containsKey(score.currentStreak)) {
      return score.currentStreak;
    }
    return null;
  }

  // ── Reassign a chore ──────────────────────────────────────

  /// Manually overrides the current assignee without affecting the rotation queue.
  Future<void> reassign(String choreId, String newUserId,
      String newUserName) async {
    final chore = await _repo.getChoreById(choreId);
    if (chore == null) return;

    chore.currentAssigneeId = newUserId;
    chore.updatedAt = DateTime.now();
    await _repo.saveChore(chore);

    await ActivityLogService().log(
      action: ActivityAction.choreReassigned,
      entityType: EntityType.chore,
      entityId: choreId,
      entityName: chore.name,
      metadata: {'newAssignee': newUserName},
    );
  }

  // ── Claim a chore (manual mode) ───────────────────────────

  Future<void> claim(String choreId, String userId) async {
    final chore = await _repo.getChoreById(choreId);
    if (chore == null) return;
    if (chore.assignmentMode != ChoreAssignmentMode.manual) return;

    chore.currentAssigneeId = userId;
    chore.updatedAt = DateTime.now();
    await _repo.saveChore(chore);
  }

  // ── App-start checks ──────────────────────────────────────

  /// On app start: reset streaks for users who missed yesterday.
  Future<void> runDailyCheck() async {
    final scores = await _repo.getAllScores();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (final score in scores) {
      if (score.lastCompletedAt == null) continue;
      final lastDate = DateTime(score.lastCompletedAt!.year,
          score.lastCompletedAt!.month, score.lastCompletedAt!.day);
      if (lastDate.isBefore(yesterday)) {
        score.currentStreak = 0;
        await _repo.saveScore(score);
      }
    }
  }

  // ── Current user helpers ──────────────────────────────────

  String? get _currentUserId {
    try {
      return Hive.box(AppConstants.settingsBox)
          .get(AppConstants.currentUserIdKey) as String?;
    } catch (_) {
      return null;
    }
  }

  String _currentUserName() {
    try {
      final userId = _currentUserId;
      if (userId == null) return '';
      final user =
          Hive.box<User>(AppConstants.usersBox).get(userId);
      return user?.name ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Convenience: complete chore as the currently active user.
  Future<ChoreCompletion?> completeAsCurrentUser(String choreId) async {
    final userId = _currentUserId;
    if (userId == null) return null;
    final userName = _currentUserName();
    return complete(choreId, userId, userName);
  }

  /// Claim chore as the currently active user.
  Future<void> claimAsCurrentUser(String choreId) async {
    final userId = _currentUserId;
    if (userId == null) return;
    await claim(choreId, userId);
  }
}
