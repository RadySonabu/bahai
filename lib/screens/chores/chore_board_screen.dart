import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/chore_definition.dart';
import '../../data/models/chore_score.dart';
import '../../data/models/user.dart';
import '../../providers/chore_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/chore_service.dart';
import 'leaderboard_screen.dart';

class ChoreBoardScreen extends ConsumerStatefulWidget {
  const ChoreBoardScreen({super.key});

  @override
  ConsumerState<ChoreBoardScreen> createState() => _ChoreBoardScreenState();
}

class _ChoreBoardScreenState extends ConsumerState<ChoreBoardScreen> {
  @override
  Widget build(BuildContext context) {
    final choresAsync = ref.watch(choresProvider);
    final users = ref.watch(usersProvider).valueOrNull ?? [];
    final activeUser = ref.watch(activeUserProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Chores'),
        actions: [
          IconButton(
            icon: const Icon(Icons.emoji_events_outlined),
            tooltip: 'Leaderboard',
            onPressed: () => context.push('/utilities/chores/leaderboard'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'chores_fab',
        onPressed: () => context.push('/utilities/chores/add'),
        child: const Icon(Icons.add),
      ),
      body: choresAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (chores) {
          if (chores.isEmpty) return _buildEmpty(context);
          return RefreshIndicator(
            color: AppTheme.primary,
            onRefresh: () async => ref.invalidate(choresProvider),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                    child: _buildSummaryCard(chores, activeUser)),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ChoreCard(
                          chore: chores[i],
                          users: users,
                          onComplete: () => _complete(chores[i]),
                          onTap: () => context
                              .push('/utilities/chores/${chores[i].id}'),
                        ),
                      ),
                      childCount: chores.length,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(List<ChoreDefinition> chores, User? user) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekEnd = today.add(Duration(days: 7 - today.weekday));
    final weekChores =
        chores.where((c) => !c.nextDueAt.isAfter(weekEnd)).toList();
    final completed = chores.where((c) => c.lastCompletedAt != null &&
        !c.lastCompletedAt!.isBefore(today)).length;
    final myRemaining = user == null
        ? 0
        : chores.where((c) =>
            c.currentAssigneeId == user.id &&
            !c.nextDueAt.isAfter(today) &&
            (c.lastCompletedAt == null ||
                c.lastCompletedAt!.isBefore(today))).length;

    final total = weekChores.length;
    final progress = total == 0 ? 1.0 : completed / total;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // Progress ring
            SizedBox(
              width: 64,
              height: 64,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.3),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  Text(
                    total == 0
                        ? '✓'
                        : '$completed/$total',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'This Week',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$completed of $total chores done',
                    style: const TextStyle(
                        fontSize: 13, color: Colors.white70),
                  ),
                  if (user != null)
                    Text(
                      'Your chores: $myRemaining remaining',
                      style: const TextStyle(
                          fontSize: 13, color: Colors.white70),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cleaning_services_outlined,
              size: 64, color: AppTheme.textSecondary),
          const SizedBox(height: 16),
          const Text('No chores yet',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          const Text('Tap + to add your first chore',
              style: TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add Chore'),
            onPressed: () => context.push('/utilities/chores/add'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(180, 48)),
          ),
        ],
      ),
    );
  }

  Future<void> _complete(ChoreDefinition chore) async {
    HapticFeedback.mediumImpact();
    final completion =
        await ref.read(choresProvider.notifier).complete(chore.id);
    if (!mounted) return;
    if (completion == null) return;

    // Check for streak milestone
    final milestone =
        await ChoreService.instance.checkMilestone(completion.completedByUserId);
    if (!mounted) return;

    if (milestone != null) {
      _showMilestoneCelebration(milestone);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Done! +${completion.pointsEarned} pts'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showMilestoneCelebration(int milestone) {
    final message = {
      3: 'Getting started! 🌱',
      7: 'One week strong! 💪',
      14: 'Two weeks! Unstoppable! 🚀',
      30: '30-day legend! 🏆',
      60: "60 days?! You're a machine! 🤖",
      100: '100-day champion! 👑',
    }[milestone] ?? 'Great streak!';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('🔥', style: TextStyle(fontSize: 36)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '$milestone-Day Streak!',
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(
                  fontSize: 16, color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Keep it up!'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Chore Card ─────────────────────────────────────────────────────────────

class _ChoreCard extends ConsumerWidget {
  final ChoreDefinition chore;
  final List<User> users;
  final VoidCallback onComplete;
  final VoidCallback onTap;

  const _ChoreCard({
    required this.chore,
    required this.users,
    required this.onComplete,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(
        chore.nextDueAt.year, chore.nextDueAt.month, chore.nextDueAt.day);
    final daysDiff = dueDay.difference(today).inDays;

    final isOverdue = daysDiff < 0;
    final isDueToday = daysDiff == 0;

    final assignee = users.where((u) => u.id == chore.currentAssigneeId).firstOrNull;

    return Dismissible(
      key: Key('chore_${chore.id}'),
      direction: DismissDirection.startToEnd,
      confirmDismiss: (_) async {
        onComplete();
        return false; // Don't actually dismiss — just trigger complete
      },
      background: Container(
        decoration: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        child: const Icon(Icons.check_circle, color: Colors.white, size: 28),
      ),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      chore.name,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary),
                    ),
                  ),
                  // Points badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.chipBg,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      '⭐ ${chore.pointValue} pt${chore.pointValue == 1 ? '' : 's'}',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  // Assignee chip
                  if (chore.assignmentMode == ChoreAssignmentMode.manual &&
                      chore.currentAssigneeId == null)
                    _UnclaimedChip(choreId: chore.id)
                  else if (assignee != null)
                    _AssigneeChip(user: assignee)
                  else
                    const SizedBox.shrink(),
                  const Spacer(),
                  // Due date badge
                  _DueBadge(
                    isOverdue: isOverdue,
                    isDueToday: isDueToday,
                    dueAt: chore.nextDueAt,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssigneeChip extends StatelessWidget {
  final User user;
  const _AssigneeChip({required this.user});

  @override
  Widget build(BuildContext context) {
    final color = Color(
        int.tryParse(user.avatarColor.replaceFirst('#', '0xFF')) ??
            0xFF4CAF50);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 10,
          backgroundColor: color,
          child: Text(
            user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
            style: const TextStyle(
                fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 4),
        Text(user.name.split(' ').first,
            style: const TextStyle(
                fontSize: 12, color: AppTheme.textSecondary)),
      ],
    );
  }
}

class _UnclaimedChip extends ConsumerWidget {
  final String choreId;
  const _UnclaimedChip({required this.choreId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () async {
        await ref.read(choresProvider.notifier).claim(choreId);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.4)),
        ),
        child: const Text(
          'Tap to Claim',
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary),
        ),
      ),
    );
  }
}

class _DueBadge extends StatelessWidget {
  final bool isOverdue;
  final bool isDueToday;
  final DateTime dueAt;
  const _DueBadge(
      {required this.isOverdue,
      required this.isDueToday,
      required this.dueAt});

  @override
  Widget build(BuildContext context) {
    final color = isOverdue
        ? Colors.red
        : isDueToday
            ? Colors.amber
            : Colors.green;
    final label = isOverdue
        ? 'Overdue'
        : isDueToday
            ? 'Due today'
            : DateFormat('MMM d').format(dueAt);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: color.withValues(alpha: 0.4))),
      child: Text(
        label,
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}
