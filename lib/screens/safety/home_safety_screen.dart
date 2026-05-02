import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/safety_presets.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/safety_item.dart';
import '../../providers/safety_provider.dart';
import '../../providers/user_provider.dart';
import 'safety_item_detail_screen.dart';

const _uuid = Uuid();

class HomeSafetyScreen extends ConsumerStatefulWidget {
  const HomeSafetyScreen({super.key});

  @override
  ConsumerState<HomeSafetyScreen> createState() => _HomeSafetyScreenState();
}

class _HomeSafetyScreenState extends ConsumerState<HomeSafetyScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final presetsLoaded = ref.watch(safetyPresetsLoadedProvider);
    final safetyAsync = ref.watch(safetyProvider);

    // Show preset setup on first access
    if (!presetsLoaded && safetyAsync.valueOrNull?.isEmpty == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showPresetSetup();
      });
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Home Safety'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.checklist_outlined), text: 'Safety Checklist'),
            Tab(icon: Icon(Icons.backpack_outlined), text: 'Emergency Kit'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'safety_fab',
        onPressed: () => context.push('/utilities/safety/add'),
        child: const Icon(Icons.add),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _ChecklistTab(
            onItemTap: (item) => _openDetail(context, item),
            onQuickCheck: (item) =>
                ref.read(safetyProvider.notifier).checkItem(item.id),
          ),
          _KitTab(
            onItemTap: (item) => _openDetail(context, item),
            onQuickCheck: (item) =>
                ref.read(safetyProvider.notifier).checkItem(item.id),
          ),
        ],
      ),
    );
  }

  void _openDetail(BuildContext context, SafetyItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SafetyItemDetailScreen(itemId: item.id),
      ),
    );
  }

  void _showPresetSetup() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _PresetSetupSheet(
        onImport: (selected) async {
          await ref
              .read(safetyProvider.notifier)
              .importPresets(selected);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text('${selected.length} items added')),
            );
          }
        },
      ),
    );
  }
}

// ── Safety Checklist Tab ───────────────────────────────────────────────────

class _ChecklistTab extends ConsumerWidget {
  final ValueChanged<SafetyItem> onItemTap;
  final ValueChanged<SafetyItem> onQuickCheck;
  const _ChecklistTab({required this.onItemTap, required this.onQuickCheck});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checklistAsync = ref.watch(safetyChecklistProvider);
    return checklistAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (items) {
        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'No safety items yet.\nTap + to add one.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
              ),
            ),
          );
        }
        return _GroupedList(
            items: items, onItemTap: onItemTap, onQuickCheck: onQuickCheck);
      },
    );
  }
}

// ── Emergency Kit Tab ──────────────────────────────────────────────────────

class _KitTab extends ConsumerWidget {
  final ValueChanged<SafetyItem> onItemTap;
  final ValueChanged<SafetyItem> onQuickCheck;
  const _KitTab({required this.onItemTap, required this.onQuickCheck});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kitAsync = ref.watch(disasterKitProvider);
    final readiness = ref.watch(kitReadinessProvider);
    return kitAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (items) {
        return Column(
          children: [
            _KitReadinessHeader(readiness: readiness),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'No kit items yet.\nTap + to add one.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppTheme.textSecondary, fontSize: 15),
                      ),
                    ))
                  : _GroupedList(
                      items: items,
                      onItemTap: onItemTap,
                      onQuickCheck: onQuickCheck,
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _KitReadinessHeader extends StatelessWidget {
  final double readiness;
  const _KitReadinessHeader({required this.readiness});

  @override
  Widget build(BuildContext context) {
    final pct = (readiness * 100).round();
    final Color color;
    final String label;
    if (pct >= 80) {
      color = Colors.green;
      label = 'Kit Ready ✅';
    } else if (pct >= 50) {
      color = Colors.amber;
      label = 'Needs Attention ⚠️';
    } else {
      color = Colors.red;
      label = 'Not Prepared ❌';
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: readiness,
                  strokeWidth: 5,
                  backgroundColor: color.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
                Text('$pct%',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: color)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text(label,
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

// ── Grouped List ───────────────────────────────────────────────────────────

class _GroupedList extends StatefulWidget {
  final List<SafetyItem> items;
  final ValueChanged<SafetyItem> onItemTap;
  final ValueChanged<SafetyItem> onQuickCheck;
  const _GroupedList(
      {required this.items,
      required this.onItemTap,
      required this.onQuickCheck});

  @override
  State<_GroupedList> createState() => _GroupedListState();
}

class _GroupedListState extends State<_GroupedList> {
  final _collapsed = <SafetyCategory>{};

  @override
  Widget build(BuildContext context) {
    // Group by category
    final Map<SafetyCategory, List<SafetyItem>> grouped = {};
    for (final item in widget.items) {
      grouped.putIfAbsent(item.category, () => []).add(item);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      children: grouped.entries.map((entry) {
        final cat = entry.key;
        final catItems = entry.value;
        final okCount =
            catItems.where((i) => i.status == SafetyStatus.ok).length;
        final collapsed = _collapsed.contains(cat);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category header
            GestureDetector(
              onTap: () => setState(() {
                if (collapsed) {
                  _collapsed.remove(cat);
                } else {
                  _collapsed.add(cat);
                }
              }),
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                child: Row(
                  children: [
                    Icon(cat.icon, size: 18, color: AppTheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${cat.label} — $okCount of ${catItems.length} OK',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary),
                      ),
                    ),
                    Icon(
                        collapsed
                            ? Icons.keyboard_arrow_right
                            : Icons.keyboard_arrow_down,
                        color: AppTheme.textSecondary),
                  ],
                ),
              ),
            ),
            if (!collapsed)
              ...catItems.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _SafetyItemCard(
                      item: item,
                      onTap: () => widget.onItemTap(item),
                      onQuickCheck: () => widget.onQuickCheck(item),
                    ),
                  )),
          ],
        );
      }).toList(),
    );
  }
}

// ── Safety Item Card ───────────────────────────────────────────────────────

class _SafetyItemCard extends StatelessWidget {
  final SafetyItem item;
  final VoidCallback onTap;
  final VoidCallback onQuickCheck;

  const _SafetyItemCard(
      {required this.item, required this.onTap, required this.onQuickCheck});

  @override
  Widget build(BuildContext context) {
    final isMissing = item.status == SafetyStatus.missing;
    return Dismissible(
      key: Key('safety_${item.id}'),
      direction: DismissDirection.startToEnd,
      confirmDismiss: (_) async {
        onQuickCheck();
        return false;
      },
      background: Container(
        decoration: BoxDecoration(
          color: Colors.green,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        child: const Icon(Icons.check, color: Colors.white, size: 28),
      ),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: isMissing
                ? Border.all(color: Colors.red, width: 1.5,
                    style: BorderStyle.solid)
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(item.name,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary)),
                        ),
                        _StatusBadge(status: item.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (item.lastCheckedAt != null)
                          Text(
                            'Checked ${_relativeTime(item.lastCheckedAt!)}',
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary),
                          )
                        else
                          const Text('Never checked',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary)),
                        if (item.nextCheckDueAt != null) ...[
                          const Text(' · ',
                              style: TextStyle(color: AppTheme.textSecondary)),
                          Text(
                            item.isCheckOverdue
                                ? 'Overdue'
                                : 'Due ${DateFormat('MMM d').format(item.nextCheckDueAt!)}',
                            style: TextStyle(
                                fontSize: 11,
                                color: item.isCheckOverdue
                                    ? Colors.red
                                    : AppTheme.textSecondary,
                                fontWeight: item.isCheckOverdue
                                    ? FontWeight.w700
                                    : FontWeight.normal),
                          ),
                        ],
                        if (item.quantity != null) ...[
                          const Text(' · ',
                              style: TextStyle(color: AppTheme.textSecondary)),
                          Text('Qty: ${item.quantity}',
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary)),
                        ],
                      ],
                    ),
                    if (item.expiryDate != null) ...[
                      const SizedBox(height: 4),
                      _ExpiryBadge(expiryDate: item.expiryDate!),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays == 0) return 'today';
    if (diff.inDays == 1) return 'yesterday';
    if (diff.inDays < 30) return '${diff.inDays} days ago';
    if (diff.inDays < 365) return '${(diff.inDays / 30).round()} months ago';
    return '${(diff.inDays / 365).round()} years ago';
  }
}

class _StatusBadge extends StatelessWidget {
  final SafetyStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(100),
        border: status == SafetyStatus.notChecked
            ? Border.all(color: Colors.grey.withValues(alpha: 0.4))
            : null,
      ),
      child: Text(
        status.label,
        style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: status.color),
      ),
    );
  }
}

class _ExpiryBadge extends StatelessWidget {
  final DateTime expiryDate;
  const _ExpiryBadge({required this.expiryDate});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final diff = expiryDate.difference(now);
    final isExpired = diff.isNegative;
    final isSoon = !isExpired && diff.inDays <= 30;
    final color = isExpired
        ? Colors.red
        : isSoon
            ? Colors.amber
            : Colors.green;
    final label = isExpired
        ? 'Expired'
        : 'Exp: ${DateFormat('MMM d, y').format(expiryDate)}';
    return Text(label,
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w600, color: color));
  }
}

// ── Preset Setup Sheet ─────────────────────────────────────────────────────

class _PresetSetupSheet extends StatefulWidget {
  final ValueChanged<List<SafetyItem>> onImport;
  const _PresetSetupSheet({required this.onImport});

  @override
  State<_PresetSetupSheet> createState() => _PresetSetupSheetState();
}

class _PresetSetupSheetState extends State<_PresetSetupSheet> {
  final Set<int> _deselected = {};

  @override
  Widget build(BuildContext context) {
    final all = allPresets;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (_, controller) => Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 16),
          const Text(
            'Set Up Safety Items',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Select items to add to your home safety checklist and emergency kit.',
              textAlign: TextAlign.center,
              style:
                  TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              controller: controller,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: all.length,
              itemBuilder: (_, i) {
                final preset = all[i];
                final selected = !_deselected.contains(i);
                return CheckboxListTile(
                  dense: true,
                  value: selected,
                  title: Text(preset.name,
                      style: const TextStyle(fontSize: 14)),
                  subtitle: Text(
                    '${preset.category.label} · ${preset.type == SafetyItemType.safetyChecklist ? "Checklist" : "Kit"}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      _deselected.remove(i);
                    } else {
                      _deselected.add(i);
                    }
                  }),
                  activeColor: AppTheme.primary,
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      // Mark presets loaded with nothing
                      widget.onImport([]);
                      Navigator.pop(context);
                    },
                    child: const Text('Start Empty'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final now = DateTime.now();
                      final items = all
                          .asMap()
                          .entries
                          .where((e) => !_deselected.contains(e.key))
                          .map((e) {
                        final p = e.value;
                        return SafetyItem(
                          id: _uuid.v4(),
                          name: p.name,
                          category: p.category,
                          type: p.type,
                          checkIntervalDays: p.checkIntervalDays,
                          createdAt: now,
                          updatedAt: now,
                        );
                      }).toList();
                      widget.onImport(items);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary),
                    child: const Text('Add Selected'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
