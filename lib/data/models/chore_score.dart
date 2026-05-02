import 'dart:convert';

enum LeaderboardPeriod { thisWeek, thisMonth, allTime }

class ChoreScore {
  final String userId;
  int totalPoints;
  int currentStreak;
  int longestStreak;
  int completedThisWeek;
  int completedThisMonth;
  DateTime? lastCompletedAt;

  ChoreScore({
    required this.userId,
    this.totalPoints = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.completedThisWeek = 0,
    this.completedThisMonth = 0,
    this.lastCompletedAt,
  });

  int pointsForPeriod(LeaderboardPeriod period) {
    switch (period) {
      case LeaderboardPeriod.thisWeek:
        return completedThisWeek;
      case LeaderboardPeriod.thisMonth:
        return completedThisMonth;
      case LeaderboardPeriod.allTime:
        return totalPoints;
    }
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'totalPoints': totalPoints,
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
        'completedThisWeek': completedThisWeek,
        'completedThisMonth': completedThisMonth,
        'lastCompletedAt': lastCompletedAt?.toIso8601String(),
      };

  static ChoreScore fromJson(Map<String, dynamic> j) => ChoreScore(
        userId: j['userId'] as String,
        totalPoints: (j['totalPoints'] as int?) ?? 0,
        currentStreak: (j['currentStreak'] as int?) ?? 0,
        longestStreak: (j['longestStreak'] as int?) ?? 0,
        completedThisWeek: (j['completedThisWeek'] as int?) ?? 0,
        completedThisMonth: (j['completedThisMonth'] as int?) ?? 0,
        lastCompletedAt: j['lastCompletedAt'] != null
            ? DateTime.parse(j['lastCompletedAt'] as String)
            : null,
      );

  String toJsonString() => jsonEncode(toJson());
  static ChoreScore fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);
}

// Streak milestone thresholds and messages
const streakMilestones = {
  3: 'Getting started! 🌱',
  7: 'One week strong! 💪',
  14: 'Two weeks! Unstoppable! 🚀',
  30: '30-day legend! 🏆',
  60: '60 days?! You\'re a machine! 🤖',
  100: '100-day champion! 👑',
};
