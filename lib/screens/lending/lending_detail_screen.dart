import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/lending_provider.dart';

class LendingDetailScreen extends ConsumerWidget {
  final String lendingId;
  const LendingDetailScreen({super.key, required this.lendingId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(lendingProvider).valueOrNull ?? [];
    final entryOrNull = items.where((e) => e.id == lendingId).firstOrNull;

    if (entryOrNull == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lending Detail')),
        body: const Center(child: Text('Entry not found')),
      );
    }

    final entry = entryOrNull;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Lending Detail'),
        actions: [
          if (!entry.isReturned)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _confirmDelete(context, ref),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _DetailCard(
            children: [
              _DetailRow(
                  icon: Icons.inventory_2_outlined,
                  label: 'Item',
                  value: entry.itemName),
              _DetailRow(
                  icon: Icons.person_outline,
                  label: 'Borrower',
                  value: entry.borrowerName),
              if (entry.borrowerContact != null)
                _DetailRow(
                    icon: Icons.phone_outlined,
                    label: 'Contact',
                    value: entry.borrowerContact!),
              _DetailRow(
                  icon: Icons.calendar_today_outlined,
                  label: 'Lent on',
                  value: _fmt(entry.lentDate)),
              if (entry.dueDate != null)
                _DetailRow(
                    icon: Icons.event_outlined,
                    label: 'Due',
                    value: _fmt(entry.dueDate!)),
              if (entry.note != null && entry.note!.isNotEmpty)
                _DetailRow(
                    icon: Icons.notes_outlined,
                    label: 'Note',
                    value: entry.note!),
            ],
          ),
          const SizedBox(height: 12),
          if (entry.isReturned) ...[
            _DetailCard(
              children: [
                _DetailRow(
                    icon: Icons.check_circle_outline,
                    label: 'Returned on',
                    value: entry.returnedDate != null
                        ? _fmt(entry.returnedDate!)
                        : '—'),
              ],
            ),
          ] else ...[
            ElevatedButton.icon(
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Mark as Returned'),
              onPressed: () async {
                await ref
                    .read(lendingProvider.notifier)
                    .markReturned(entry);
                if (context.mounted) context.pop();
              },
            ),
          ],
        ],
      ),
    );
  }

  String _fmt(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete entry?'),
        content:
            const Text('This will remove this lending entry permanently.'),
        actions: [
          TextButton(
              onPressed: () => dialogContext.pop(false),
              child: const Text('Cancel')),
          TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () => dialogContext.pop(true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(lendingProvider.notifier).delete(lendingId);
      if (context.mounted) context.pop();
    }
  }
}

class _DetailCard extends StatelessWidget {
  final List<Widget> children;
  const _DetailCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.textSecondary),
          const SizedBox(width: 10),
          Text('$label: ',
              style: const TextStyle(
                  fontSize: 14, color: AppTheme.textSecondary)),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary)),
          ),
        ],
      ),
    );
  }
}
