import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/chore_definition.dart';
import '../../data/models/chore_completion.dart';
import '../../data/models/user.dart';
import '../../providers/chore_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/chore_service.dart';

class ChoreDetailScreen extends ConsumerStatefulWidget {
  final String choreId;
  const ChoreDetailScreen({super.key, required this.choreId});

  @override
  ConsumerState<ChoreDetailScreen> createState() => _ChoreDetailScreenState();
}

class _ChoreDetailScreenState extends ConsumerState<ChoreDetailScreen> {
  bool _completing = false;

  @override
  Widget build(BuildContext context) {
    final choresAsync = ref.watch(choresProvider);
    final users = ref.watch(usersProvider).valueOrNull ?? [];
    final activeUser = ref.watch(activeUserProvider);
    final completionsAsync =
        ref.watch(choreCompletionsProvider(widget.choreId));

    final chore = choresAsync.valueOrNull
        ?.where((c) => c.id == widget.choreId)
        .firstOrNull;

    if (chore == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chore')),
        body: const Center(child: Text('Chore not found')),
      );
    }

    final assignee =
        users.where((u) => u.id == chore.currentAssigneeId).firstOrNull;
    final isViewer = activeUser?.role == UserRole.viewer;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(chore.name),
        actions: [
          if (!isViewer)
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'delete') _confirmDelete(chore);
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete', style: TextStyle(color: Colors.red))),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Status card
          _infoCard(chore, assignee),
          const SizedBox(height: 16),

          // Actions
          if (!isViewer) ...[
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                icon: _completing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check_circle_outline),
                label: const Text('Mark Complete'),
                onPressed: _completing ? null : () => _complete(chore),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.swap_horiz_outlined),
              label: const Text('Reassign'),
              onPressed: () => _showReassignSheet(chore, users),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                side: BorderSide(color: AppTheme.primary.withValues(alpha: 0.6)),
                foregroundColor: AppTheme.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Details
          _detailsCard(chore, users),
          const SizedBox(height: 16),

          // Completion history
          const Text('Completion History',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          completionsAsync.when(
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
            data: (completions) => completions.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No completions yet',
                        style:
                            TextStyle(color: AppTheme.textSecondary)))
                : Column(
                    children: completions
                        .take(20)
                        .map((c) => _CompletionRow(completion: c))
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(ChoreDefinition chore, User? assignee) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(
        chore.nextDueAt.year, chore.nextDueAt.month, chore.nextDueAt.day);
    final isOverdue = dueDay.isBefore(today);
    final isDueToday = dueDay.isAtSameMomentAs(today);

    Color statusColor = Colors.green;
    String statusLabel = 'Upcoming';
    if (isOverdue) {
      statusColor = Colors.red;
      statusLabel = 'Overdue';
    } else if (isDueToday) {
      statusColor = Colors.amber;
      statusLabel = 'Due Today';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 8,
                offset: Offset(0, 2))
          ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(statusLabel,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusColor)),
              ),
              const Spacer(),
              Text(
                'Due: ${DateFormat('MMM d, y').format(chore.nextDueAt)}',
                style: const TextStyle(
                    fontSize: 13, color: AppTheme.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (assignee != null) ...[
            const Text('Assigned to',
                style: TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary)),
            const SizedBox(height: 4),
            Text(assignee.name,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary)),
          ] else ...[
            Text(
              chore.assignmentMode == ChoreAssignmentMode.manual
                  ? 'Unclaimed — anyone can take this'
                  : 'No assignee',
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailsCard(ChoreDefinition chore, List<User> users) {
    String recurrenceLabel = switch (chore.recurrenceType) {
      ChoreRecurrence.daily => 'Daily',
      ChoreRecurrence.weekly => 'Weekly',
      ChoreRecurrence.biweekly => 'Every 2 weeks',
      ChoreRecurrence.monthly => 'Monthly',
    };

    String assignmentLabel = switch (chore.assignmentMode) {
      ChoreAssignmentMode.fairRotation => 'Fair Rotation',
      ChoreAssignmentMode.fixed => 'Fixed',
      ChoreAssignmentMode.manual => 'Manual (anyone can claim)',
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 8,
                offset: Offset(0, 2))
          ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DetailRow(label: 'Frequency', value: recurrenceLabel),
          _DetailRow(label: 'Assignment', value: assignmentLabel),
          _DetailRow(
              label: 'Points',
              value:
                  '${chore.pointValue} pt${chore.pointValue == 1 ? '' : 's'} per completion'),
          if (chore.description != null && chore.description!.isNotEmpty)
            _DetailRow(label: 'Notes', value: chore.description!),
          if (chore.lastCompletedAt != null)
            _DetailRow(
                label: 'Last completed',
                value: DateFormat('MMM d, y')
                    .format(chore.lastCompletedAt!)),
          if (chore.assignmentMode == ChoreAssignmentMode.fairRotation &&
              chore.rotationQueue.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Rotation Queue',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              children: chore.rotationQueue.asMap().entries.map((e) {
                final u =
                    users.where((u) => u.id == e.value).firstOrNull;
                return Chip(
                  label: Text(
                      '${e.key + 1}. ${u?.name.split(' ').first ?? e.value}',
                      style: const TextStyle(fontSize: 12)),
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _complete(ChoreDefinition chore) async {
    HapticFeedback.mediumImpact();
    setState(() => _completing = true);
    try {
      final completion =
          await ref.read(choresProvider.notifier).complete(chore.id);
      if (!mounted) return;
      if (completion == null) return;

      final milestone = await ChoreService.instance
          .checkMilestone(completion.completedByUserId);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(milestone != null
            ? '🔥 ${milestone}-day streak!'
            : 'Done! +${completion.pointsEarned} pts'),
        behavior: SnackBarBehavior.floating,
      ));
    } finally {
      if (mounted) setState(() => _completing = false);
    }
  }

  void _showReassignSheet(ChoreDefinition chore, List<User> users) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            const Text('Reassign Chore',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            ...users.map((u) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Color(int.tryParse(
                            u.avatarColor.replaceFirst('#', '0xFF')) ??
                        0xFF4CAF50),
                    child: Text(
                        u.name.isNotEmpty ? u.name[0].toUpperCase() : '?',
                        style: const TextStyle(color: Colors.white)),
                  ),
                  title: Text(u.name),
                  trailing: chore.currentAssigneeId == u.id
                      ? const Icon(Icons.check, color: AppTheme.primary)
                      : null,
                  onTap: () async {
                    sheetCtx.pop();
                    await ref
                        .read(choresProvider.notifier)
                        .reassign(chore.id, u.id, u.name);
                  },
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(ChoreDefinition chore) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Chore'),
        content: Text('Delete "${chore.name}"?'),
        actions: [
          TextButton(
              onPressed: () => ctx.pop(), child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () async {
              ctx.pop();
              await ref.read(choresProvider.notifier).delete(chore.id);
              if (mounted) context.pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 13, color: AppTheme.textSecondary)),
          ),
          Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary))),
        ],
      ),
    );
  }
}

class _CompletionRow extends StatelessWidget {
  final ChoreCompletion completion;
  const _CompletionRow({required this.completion});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(right: 10, top: 4),
            decoration: BoxDecoration(
                color: completion.wasOnTime ? Colors.green : Colors.orange,
                shape: BoxShape.circle),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(completion.completedByUserName,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary)),
                Text(
                  '${DateFormat('MMM d, y · h:mm a').format(completion.completedAt)}'
                  '  •  +${completion.pointsEarned} pts'
                  '${completion.wasOnTime ? '' : '  •  late'}',
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
