import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/chore_score.dart';
import '../../data/models/user.dart';
import '../../providers/chore_provider.dart';
import '../../providers/user_provider.dart';

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  LeaderboardPeriod _period = LeaderboardPeriod.thisWeek;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _period = LeaderboardPeriod.values[_tabController.index];
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scoresAsync = ref.watch(choreScoresProvider);
    final users = ref.watch(usersProvider).valueOrNull ?? [];
    final activeUser = ref.watch(activeUserProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Leaderboard'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'This Week'),
            Tab(text: 'This Month'),
            Tab(text: 'All Time'),
          ],
        ),
      ),
      body: scoresAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (scores) {
          if (users.length < 2) {
            return _buildSoloCard(scores, users, activeUser);
          }
          // Build ranked list
          final ranked = _buildRanked(scores, users, _period);
          if (ranked.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No completions yet.\nComplete chores to appear on the leaderboard!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: ranked.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _RankRow(
              rank: i + 1,
              user: ranked[i].user,
              score: ranked[i].score,
              points: ranked[i].score?.pointsForPeriod(_period) ?? 0,
              isCurrentUser: ranked[i].user.id == activeUser?.id,
              period: _period,
            ),
          );
        },
      ),
    );
  }

  List<_RankEntry> _buildRanked(
      List<ChoreScore> scores, List<User> users, LeaderboardPeriod period) {
    final entries = users.map((u) {
      final score = scores.where((s) => s.userId == u.id).firstOrNull;
      return _RankEntry(user: u, score: score);
    }).toList();

    entries.sort((a, b) {
      final aPoints = a.score?.pointsForPeriod(period) ?? 0;
      final bPoints = b.score?.pointsForPeriod(period) ?? 0;
      return bPoints.compareTo(aPoints);
    });

    return entries;
  }

  Widget _buildSoloCard(
      List<ChoreScore> scores, List<User> users, User? activeUser) {
    final score = activeUser == null
        ? null
        : scores.where((s) => s.userId == activeUser.id).firstOrNull;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events_outlined,
                size: 64, color: AppTheme.primary),
            const SizedBox(height: 16),
            const Text(
              'Personal Stats',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              'No competition yet.\nAdd household members to compete!',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            if (score != null) ...[
              const SizedBox(height: 24),
              _StatPill(
                  label: 'Total Points',
                  value: '${score.totalPoints}'),
              const SizedBox(height: 8),
              _StatPill(
                  label: 'Current Streak',
                  value: '🔥 ${score.currentStreak} days'),
              const SizedBox(height: 8),
              _StatPill(
                  label: 'Longest Streak',
                  value: '${score.longestStreak} days'),
            ],
          ],
        ),
      ),
    );
  }
}

class _RankEntry {
  final User user;
  final ChoreScore? score;
  _RankEntry({required this.user, required this.score});
}

class _RankRow extends StatelessWidget {
  final int rank;
  final User user;
  final ChoreScore? score;
  final int points;
  final bool isCurrentUser;
  final LeaderboardPeriod period;

  const _RankRow({
    required this.rank,
    required this.user,
    required this.score,
    required this.points,
    required this.isCurrentUser,
    required this.period,
  });

  @override
  Widget build(BuildContext context) {
    final medalColor = rank == 1
        ? const Color(0xFFFFD700)
        : rank == 2
            ? const Color(0xFFC0C0C0)
            : rank == 3
                ? const Color(0xFFCD7F32)
                : AppTheme.chipBg;

    final textColor = rank <= 3 ? Colors.white : AppTheme.textPrimary;

    final avatarColor = Color(
        int.tryParse(user.avatarColor.replaceFirst('#', '0xFF')) ??
            0xFF4CAF50);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? AppTheme.primary.withValues(alpha: 0.08)
            : AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: isCurrentUser
            ? Border.all(
                color: AppTheme.primary.withValues(alpha: 0.3))
            : null,
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 6,
              offset: Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          // Rank badge
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
                color: medalColor, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: rank == 1
                ? const Icon(Icons.emoji_events, color: Colors.white, size: 18)
                : Text(
                    '$rank',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: textColor),
                  ),
          ),
          const SizedBox(width: 12),
          // Avatar
          CircleAvatar(
            radius: 18,
            backgroundColor: avatarColor,
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          // Name + streak
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary)),
                if (score != null && score!.currentStreak > 0)
                  Text('🔥 ${score!.currentStreak} day streak',
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary)),
              ],
            ),
          ),
          // Points
          Text(
            '$points pts',
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.primary),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  const _StatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 6, offset: Offset(0, 2))
          ]),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          const SizedBox(width: 12),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppTheme.primary)),
        ],
      ),
    );
  }
}
