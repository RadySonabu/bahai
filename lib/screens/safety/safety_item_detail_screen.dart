import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/safety_item.dart';
import '../../data/models/user.dart';
import '../../providers/safety_provider.dart';
import '../../providers/user_provider.dart';

class SafetyItemDetailScreen extends ConsumerStatefulWidget {
  final String itemId;
  const SafetyItemDetailScreen({super.key, required this.itemId});

  @override
  ConsumerState<SafetyItemDetailScreen> createState() =>
      _SafetyItemDetailScreenState();
}

class _SafetyItemDetailScreenState
    extends ConsumerState<SafetyItemDetailScreen> {
  bool _checking = false;

  @override
  Widget build(BuildContext context) {
    final safetyAsync = ref.watch(safetyProvider);
    final activeUser = ref.watch(activeUserProvider);
    final isViewer = activeUser?.role == UserRole.viewer;

    final item = safetyAsync.valueOrNull
        ?.where((i) => i.id == widget.itemId)
        .firstOrNull;

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Safety Item')),
        body: const Center(child: Text('Item not found')),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(item.name),
        actions: [
          if (!isViewer)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'delete') _confirmDelete(item);
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                    value: 'delete',
                    child:
                        Text('Delete', style: TextStyle(color: Colors.red))),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Status selector
          if (!isViewer) ...[
            const Text('Status',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary)),
            const SizedBox(height: 8),
            _StatusSelector(
              current: item.status,
              onSelect: (s) => _updateStatus(item, s),
            ),
            const SizedBox(height: 16),
          ],

          // Check button
          if (!isViewer) ...[
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                icon: _checking
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check_circle_outline),
                label: const Text('Mark as Checked'),
                onPressed: _checking ? null : () => _check(item),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Details card
          _detailCard(item),

          // Note
          if (item.note != null && item.note!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline,
                      color: Colors.amber, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(item.note!,
                          style: const TextStyle(
                              color: AppTheme.textPrimary, fontSize: 13))),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailCard(SafetyItem item) {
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
          _Row('Category', item.category.label),
          _Row('Type',
              item.type == SafetyItemType.safetyChecklist
                  ? 'Safety Checklist'
                  : 'Emergency Kit'),
          if (item.checkIntervalDays != null)
            _Row('Check every',
                '${item.checkIntervalDays} days'),
          if (item.lastCheckedAt != null)
            _Row('Last checked',
                DateFormat('MMM d, y').format(item.lastCheckedAt!)),
          if (item.nextCheckDueAt != null)
            _Row(
              'Next check due',
              DateFormat('MMM d, y').format(item.nextCheckDueAt!),
              valueColor:
                  item.isCheckOverdue ? Colors.red : AppTheme.textPrimary,
            ),
          if (item.expiryDate != null)
            _Row(
              'Expiry date',
              DateFormat('MMM d, y').format(item.expiryDate!),
              valueColor:
                  item.isExpiryOverdue ? Colors.red : AppTheme.textPrimary,
            ),
          if (item.quantity != null)
            _Row('Quantity', '${item.quantity}'),
        ],
      ),
    );
  }

  Future<void> _check(SafetyItem item) async {
    setState(() => _checking = true);
    try {
      await ref.read(safetyProvider.notifier).checkItem(item.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Checked! Next reminder scheduled.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _updateStatus(SafetyItem item, SafetyStatus status) async {
    String? note;
    if (status == SafetyStatus.needsAttention ||
        status == SafetyStatus.missing) {
      note = await _askForNote();
    }
    await ref
        .read(safetyProvider.notifier)
        .updateStatus(item.id, status, note: note);
  }

  Future<String?> _askForNote() async {
    final ctrl = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Note (optional)'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: "What's wrong?"),
          maxLines: 2,
        ),
        actions: [
          TextButton(
              onPressed: () => ctx.pop(null), child: const Text('Skip')),
          TextButton(
              onPressed: () => ctx.pop(ctrl.text.trim()),
              child: const Text('Save')),
        ],
      ),
    );
    ctrl.dispose();
    return result?.isEmpty == true ? null : result;
  }

  void _confirmDelete(SafetyItem item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text('Delete "${item.name}"?'),
        actions: [
          TextButton(
              onPressed: () => ctx.pop(), child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () async {
              ctx.pop();
              await ref
                  .read(safetyProvider.notifier)
                  .delete(item.id);
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _StatusSelector extends StatelessWidget {
  final SafetyStatus current;
  final ValueChanged<SafetyStatus> onSelect;
  const _StatusSelector({required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: SafetyStatus.values.map((s) {
        final isSelected = s == current;
        return GestureDetector(
          onTap: () => onSelect(s),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color:
                  isSelected ? s.color : s.color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                  color: s.color.withValues(alpha: isSelected ? 1 : 0.4)),
            ),
            child: Text(
              s.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : s.color,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _Row(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 13, color: AppTheme.textSecondary)),
          ),
          Expanded(
              child: Text(value,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: valueColor ?? AppTheme.textPrimary))),
        ],
      ),
    );
  }
}
