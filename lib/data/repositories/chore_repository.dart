import 'package:hive/hive.dart';
import '../models/chore_definition.dart';
import '../models/chore_completion.dart';
import '../models/chore_score.dart';
import '../../core/constants/app_constants.dart';

class ChoreRepository {
  ChoreRepository._();
  static final ChoreRepository instance = ChoreRepository._();

  Box<String> get _defsBox => Hive.box<String>(AppConstants.choreDefinitionsBox);
  Box<String> get _compsBox => Hive.box<String>(AppConstants.choreCompletionsBox);
  Box<String> get _scoresBox => Hive.box<String>(AppConstants.choreScoresBox);

  // ── Chore Definitions ─────────────────────────────────────

  Future<List<ChoreDefinition>> getAllChores() async {
    return _defsBox.values
        .map((s) => ChoreDefinition.fromJsonString(s))
        .toList()
      ..sort((a, b) => a.nextDueAt.compareTo(b.nextDueAt));
  }

  Future<ChoreDefinition?> getChoreById(String id) async {
    final s = _defsBox.get(id);
    if (s == null) return null;
    return ChoreDefinition.fromJsonString(s);
  }

  Future<void> saveChore(ChoreDefinition chore) async {
    await _defsBox.put(chore.id, chore.toJsonString());
  }

  Future<void> deleteChore(String id) async {
    await _defsBox.delete(id);
  }

  Future<List<ChoreDefinition>> getChoresDueToday() async {
    final all = await getAllChores();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return all.where((c) {
      final due = DateTime(c.nextDueAt.year, c.nextDueAt.month, c.nextDueAt.day);
      return !due.isAfter(today);
    }).toList();
  }

  Future<List<ChoreDefinition>> getChoresForUser(String userId) async {
    final all = await getAllChores();
    return all.where((c) => c.currentAssigneeId == userId).toList();
  }

  // ── Chore Completions ─────────────────────────────────────

  Future<List<ChoreCompletion>> getAllCompletions() async {
    return _compsBox.values
        .map((s) => ChoreCompletion.fromJsonString(s))
        .toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
  }

  Future<List<ChoreCompletion>> getCompletionsForChore(String choreId) async {
    final all = await getAllCompletions();
    return all.where((c) => c.choreId == choreId).toList();
  }

  Future<List<ChoreCompletion>> getCompletionsForUser(String userId) async {
    final all = await getAllCompletions();
    return all.where((c) => c.completedByUserId == userId).toList();
  }

  Future<void> saveCompletion(ChoreCompletion completion) async {
    await _compsBox.put(completion.id, completion.toJsonString());
  }

  // ── Chore Scores ──────────────────────────────────────────

  Future<ChoreScore?> getScoreForUser(String userId) async {
    final s = _scoresBox.get(userId);
    if (s == null) return null;
    return ChoreScore.fromJsonString(s);
  }

  Future<List<ChoreScore>> getAllScores() async {
    return _scoresBox.values
        .map((s) => ChoreScore.fromJsonString(s))
        .toList();
  }

  Future<void> saveScore(ChoreScore score) async {
    await _scoresBox.put(score.userId, score.toJsonString());
  }

  Future<ChoreScore> getOrCreateScore(String userId) async {
    final existing = await getScoreForUser(userId);
    if (existing != null) return existing;
    final score = ChoreScore(userId: userId);
    await saveScore(score);
    return score;
  }

  // Resets weekly/monthly counters — called at period boundaries.
  Future<void> resetWeeklyCounters() async {
    final scores = await getAllScores();
    for (final score in scores) {
      score.completedThisWeek = 0;
      await saveScore(score);
    }
  }

  Future<void> resetMonthlyCounters() async {
    final scores = await getAllScores();
    for (final score in scores) {
      score.completedThisMonth = 0;
      await saveScore(score);
    }
  }
}
