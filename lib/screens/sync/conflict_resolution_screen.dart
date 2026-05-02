import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/sync/sync_conflict.dart';
import '../../providers/lan_sync_provider.dart';

class ConflictResolutionScreen extends ConsumerWidget {
  const ConflictResolutionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conflicts = ref.watch(pendingConflictsProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Resolve Conflicts'),
        leading: const BackButton(),
        actions: conflicts.isEmpty
            ? null
            : [
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    final notifier =
                        ref.read(pendingConflictsProvider.notifier);
                    if (v == 'keep_all') await notifier.resolveAll(true);
                    if (v == 'use_all') await notifier.resolveAll(false);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'keep_all',
                      child: Text('Keep All Mine'),
                    ),
                    const PopupMenuItem(
                      value: 'use_all',
                      child: Text('Use All Theirs'),
                    ),
                  ],
                ),
              ],
      ),
      body: conflicts.isEmpty
          ? _EmptyState()
          : Column(
              children: [
                // Bulk action bar
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  color: AppTheme.surface,
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final ok = await _confirmBulk(context, 'Keep Mine');
                            if (ok == true) {
                              await ref
                                  .read(pendingConflictsProvider.notifier)
                                  .resolveAll(true);
                            }
                          },
                          child: const Text('Resolve All — Keep Mine'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            final ok = await _confirmBulk(context, 'Use Theirs');
                            if (ok == true) {
                              await ref
                                  .read(pendingConflictsProvider.notifier)
                                  .resolveAll(false);
                            }
                          },
                          style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.primary),
                          child: const Text('Resolve All — Use Theirs'),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    itemCount: conflicts.length,
                    separatorBuilder: (ctx, i) => const SizedBox(height: 16),
                    itemBuilder: (_, i) =>
                        _ConflictCard(conflict: conflicts[i]),
                  ),
                ),
              ],
            ),
    );
  }

  Future<bool?> _confirmBulk(BuildContext context, String action) =>
      showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('$action for all?'),
          content: const Text(
              'This will resolve all pending conflicts at once.'),
          actions: [
            TextButton(
                onPressed: () => ctx.pop(false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => ctx.pop(true),
                child: Text(action)),
          ],
        ),
      );
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline,
                size: 64, color: Colors.green[400]),
            const SizedBox(height: 16),
            const Text('No conflicts',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary)),
            const SizedBox(height: 8),
            const Text('All synced data is in agreement.',
                style: TextStyle(
                    fontSize: 14, color: AppTheme.textSecondary)),
          ],
        ),
      );
}

// ── Individual conflict card ───────────────────────────────────────────────────

class _ConflictCard extends ConsumerStatefulWidget {
  final SyncConflict conflict;
  const _ConflictCard({required this.conflict});

  @override
  ConsumerState<_ConflictCard> createState() => _ConflictCardState();
}

class _ConflictCardState extends ConsumerState<_ConflictCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.conflict;
    final diff = c.diffedFields;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    c.entityType.toUpperCase(),
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.amber,
                        letterSpacing: 0.8),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    c.entityName,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(Icons.warning_amber_rounded,
                    color: Colors.amber, size: 20),
              ],
            ),
          ),

          // Timestamps
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Row(
              children: [
                _TimeChip('This device', c.localUpdatedAt,
                    color: AppTheme.primary),
                const SizedBox(width: 8),
                _TimeChip(c.remoteDeviceName, c.remoteUpdatedAt,
                    color: Colors.deepPurple),
              ],
            ),
          ),

          // Changed fields (if expanded)
          if (_expanded && diff.isNotEmpty) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('CHANGED FIELDS',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppTheme.textSecondary)),
                  const SizedBox(height: 8),
                  ...diff.entries.map((e) => _FieldRow(
                        fieldName: e.key,
                        localValue: e.value.local,
                        remoteValue: e.value.remote,
                        remoteName: c.remoteDeviceName,
                      )),
                ],
              ),
            ),
          ],

          const Divider(height: 1),

          // Actions
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Compare toggle
                TextButton.icon(
                  icon: Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                  ),
                  label: Text(_expanded ? 'Hide' : 'Compare'),
                  onPressed: () => setState(() => _expanded = !_expanded),
                  style: TextButton.styleFrom(
                      foregroundColor: AppTheme.textSecondary),
                ),
                const Spacer(),
                // Keep Mine
                OutlinedButton(
                  onPressed: () => _resolve(true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.green[700],
                    side: BorderSide(color: Colors.green[400]!),
                  ),
                  child: const Text('Keep Mine'),
                ),
                const SizedBox(width: 8),
                // Use Theirs
                FilledButton(
                  onPressed: () => _resolve(false),
                  style: FilledButton.styleFrom(
                      backgroundColor: Colors.green[700]),
                  child: const Text('Use Theirs'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _resolve(bool keepLocal) async {
    await ref
        .read(pendingConflictsProvider.notifier)
        .resolve(widget.conflict, keepLocal);
  }
}

class _TimeChip extends StatelessWidget {
  final String label;
  final DateTime time;
  final Color color;
  const _TimeChip(this.label, this.time, {required this.color});

  String get _rel {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d').format(time);
  }

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: color)),
            Text(_rel,
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textSecondary)),
          ],
        ),
      );
}

class _FieldRow extends StatelessWidget {
  final String fieldName;
  final dynamic localValue;
  final dynamic remoteValue;
  final String remoteName;
  const _FieldRow({
    required this.fieldName,
    required this.localValue,
    required this.remoteValue,
    required this.remoteName,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _humanise(fieldName),
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary,
                letterSpacing: 0.4),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('${localValue ?? '—'}',
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textPrimary)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: Colors.amber.withValues(alpha: 0.3)),
                  ),
                  child: Text('${remoteValue ?? '—'}',
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textPrimary)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _humanise(String key) {
    // camelCase → Title Case with spaces
    return key
        .replaceAllMapped(
            RegExp(r'([A-Z])'), (m) => ' ${m.group(0)}')
        .trim()
        .split(' ')
        .map((w) =>
            w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
