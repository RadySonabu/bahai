import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/lending_entry.dart';
import '../../providers/lending_provider.dart';

class LendingScreen extends ConsumerWidget {
  const LendingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncItems = ref.watch(lendingProvider);
    final items = asyncItems.valueOrNull ?? [];
    final active = items.where((e) => !e.isReturned).toList();
    final returned = items.where((e) => e.isReturned).toList();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Lending Tracker')),
      body: items.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.handshake_outlined,
                      size: 64, color: AppTheme.textSecondary),
                  SizedBox(height: 16),
                  Text(
                    'No lending entries yet',
                    style: TextStyle(
                        fontSize: 16,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tap + to track a lent item',
                    style:
                        TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                if (active.isNotEmpty) ...[
                  const _SectionLabel('Active'),
                  ...active.map((entry) => _LendingCard(entry: entry)),
                ],
                if (returned.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ExpansionTile(
                    title: Text(
                      'Returned (${returned.length})',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppTheme.textSecondary),
                    ),
                    initiallyExpanded: false,
                    children:
                        returned.map((e) => _LendingCard(entry: e)).toList(),
                  ),
                ],
              ],
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'lending_fab',
        onPressed: () => _showAddSheet(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AddLendingSheet(ref: ref),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppTheme.textSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _LendingCard extends ConsumerWidget {
  final LendingEntry entry;

  const _LendingCard({required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    return Dismissible(
      key: Key(entry.id),
      direction: entry.isReturned
          ? DismissDirection.none
          : DismissDirection.startToEnd,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 16),
        decoration: BoxDecoration(
          color: AppTheme.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.check_circle_outline, color: Colors.white),
      ),
      onDismissed: (_) =>
          ref.read(lendingProvider.notifier).markReturned(entry),
      child: GestureDetector(
        onTap: () => context.push('/utilities/lending/${entry.id}'),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 6,
                  offset: Offset(0, 2))
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.itemName,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lent to ${entry.borrowerName}',
                      style: const TextStyle(
                          fontSize: 13, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              if (_dueBadge() != null) _dueBadge()!,
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _dueBadge() {
    if (entry.isReturned) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
            color: Colors.green[100], borderRadius: BorderRadius.circular(100)),
        child: Text('Returned',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.green[700])),
      );
    }
    if (entry.dueDate == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
            color: Colors.grey[200], borderRadius: BorderRadius.circular(100)),
        child: const Text('No due date',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary)),
      );
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(
        entry.dueDate!.year, entry.dueDate!.month, entry.dueDate!.day);
    final diff = due.difference(today).inDays;

    Color bg;
    Color fg;
    String label;

    if (diff < 0) {
      bg = Colors.red[100]!;
      fg = Colors.red[700]!;
      label = 'Overdue';
    } else if (diff == 0) {
      bg = Colors.orange[100]!;
      fg = Colors.orange[700]!;
      label = 'Due today';
    } else {
      bg = Colors.blue[100]!;
      fg = Colors.blue[700]!;
      label = 'Due in $diff day${diff == 1 ? '' : 's'}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(100)),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

class _AddLendingSheet extends StatefulWidget {
  final WidgetRef ref;
  const _AddLendingSheet({required this.ref});

  @override
  State<_AddLendingSheet> createState() => _AddLendingSheetState();
}

class _AddLendingSheetState extends State<_AddLendingSheet> {
  final _itemCtrl = TextEditingController();
  final _borrowerCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  DateTime _lentDate = DateTime.now();
  DateTime? _dueDate;
  bool _loading = false;

  @override
  void dispose() {
    _itemCtrl.dispose();
    _borrowerCtrl.dispose();
    _contactCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Lend Item',
                style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextField(
              controller: _itemCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Item name *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _borrowerCtrl,
              textCapitalization: TextCapitalization.words,
              decoration:
                  const InputDecoration(hintText: 'Borrower name *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _contactCtrl,
              decoration: const InputDecoration(
                  hintText: 'Contact (optional)'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 10),
            _DateRow(
              label: 'Lent date',
              date: _lentDate,
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _lentDate,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) setState(() => _lentDate = picked);
              },
            ),
            const SizedBox(height: 8),
            _DateRow(
              label: 'Due date (optional)',
              date: _dueDate,
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate:
                      _dueDate ?? DateTime.now().add(const Duration(days: 7)),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) setState(() => _dueDate = picked);
              },
              onClear: () => setState(() => _dueDate = null),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              decoration:
                  const InputDecoration(hintText: 'Note (optional)'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_itemCtrl.text.trim().isEmpty || _borrowerCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Item name and borrower are required')));
      return;
    }
    setState(() => _loading = true);
    await widget.ref.read(lendingProvider.notifier).add(
          itemName: _itemCtrl.text.trim(),
          borrowerName: _borrowerCtrl.text.trim(),
          borrowerContact: _contactCtrl.text.trim().isEmpty
              ? null
              : _contactCtrl.text.trim(),
          lentDate: _lentDate,
          dueDate: _dueDate,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        );
    if (mounted) Navigator.pop(context);
  }
}

class _DateRow extends StatelessWidget {
  final String label;
  final DateTime? date;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DateRow(
      {required this.label,
      required this.date,
      required this.onTap,
      this.onClear});

  String _fmt(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                size: 16, color: AppTheme.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                date != null ? '$label: ${_fmt(date!)}' : label,
                style: TextStyle(
                  fontSize: 14,
                  color:
                      date != null ? AppTheme.textPrimary : AppTheme.textSecondary,
                ),
              ),
            ),
            if (onClear != null && date != null)
              GestureDetector(
                onTap: onClear,
                child: const Icon(Icons.close,
                    size: 16, color: AppTheme.textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}
