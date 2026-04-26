import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/moving_item.dart';
import '../../providers/moving_provider.dart';
import '../../providers/item_provider.dart';
import '../../providers/room_provider.dart';

const _uuid = Uuid();

class MovingScreen extends ConsumerStatefulWidget {
  const MovingScreen({super.key});

  @override
  ConsumerState<MovingScreen> createState() => _MovingScreenState();
}

class _MovingScreenState extends ConsumerState<MovingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sessionAsync = ref.watch(movingSessionProvider);
    final session = sessionAsync.valueOrNull;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Moving Mode'),
            if (session != null)
              Text(
                session.name,
                style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w400),
              ),
          ],
        ),
        actions: [
          if (session != null)
            IconButton(
              icon: const Icon(Icons.stop_circle_outlined, color: Colors.red),
              tooltip: 'End Session',
              onPressed: () => _confirmEndSession(context),
            ),
        ],
        bottom: session != null
            ? TabBar(
                controller: _tabCtrl,
                tabs: const [
                  Tab(text: 'To Pack'),
                  Tab(text: 'Packed'),
                ],
              )
            : null,
      ),
      body: session == null
          ? _buildNoSession()
          : _buildWithSession(),
      floatingActionButton: session == null
          ? null
          : FloatingActionButton(
              heroTag: 'moving_fab',
              onPressed: () => _showAddItemsDialog(context),
              child: const Icon(Icons.add),
            ),
    );
  }

  Widget _buildNoSession() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.move_to_inbox_outlined,
              size: 64, color: AppTheme.textSecondary),
          const SizedBox(height: 16),
          const Text(
            'No active moving session',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 8),
          const Text(
            'Start a session to track your packing',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.play_arrow_outlined),
            label: const Text('Start Moving Session'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(220, 48)),
            onPressed: () => _showStartSessionDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildWithSession() {
    final movingItemsAsync = ref.watch(movingItemsProvider);
    final items = movingItemsAsync.valueOrNull ?? [];
    final toPack = items.where((i) => !i.isPacked).toList();
    final packed = items.where((i) => i.isPacked).toList();

    return Column(
      children: [
        // Progress bar
        if (items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${packed.length} of ${items.length} items packed',
                  style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: LinearProgressIndicator(
                    value: items.isEmpty ? 0 : packed.length / items.length,
                    backgroundColor: Colors.grey[200],
                    color: AppTheme.primary,
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _ToPackTab(items: toPack),
              _PackedTab(items: packed),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showStartSessionDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Start Moving Session'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Session name (e.g. Move to new apartment)'),
        ),
        actions: [
          TextButton(
            onPressed: () => dialogContext.pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) {
                dialogContext.pop();
                await ref.read(movingSessionProvider.notifier).startSession(name);
              }
            },
            child: const Text('Start', style: TextStyle(color: AppTheme.primary)),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _confirmEndSession(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End Moving Session?'),
        content: const Text(
            'This will end the session and clear all packed items.'),
        actions: [
          TextButton(
            onPressed: () => dialogContext.pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => dialogContext.pop(true),
            child: const Text('End Session'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(movingSessionProvider.notifier).endSession();
    }
  }

  void _showAddItemsDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AddMovingItemsSheet(ref: ref),
    );
  }
}

class _ToPackTab extends ConsumerWidget {
  final List<MovingItem> items;
  const _ToPackTab({required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'All items packed!',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
        ),
      );
    }

    // Group by room
    final byRoom = <String, List<MovingItem>>{};
    for (final item in items) {
      byRoom.putIfAbsent(item.roomName, () => []).add(item);
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: byRoom.entries.map((e) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
              child: Row(
                children: [
                  Text(
                    e.key.toUpperCase(),
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                        letterSpacing: 0.8),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _packAllInRoom(ref, e.value),
                    style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2)),
                    child: const Text('Pack all',
                        style: TextStyle(
                            fontSize: 12, color: AppTheme.primary)),
                  ),
                ],
              ),
            ),
            ...e.value.map((item) => _MovingItemTile(item: item)),
          ],
        );
      }).toList(),
    );
  }

  Future<void> _packAllInRoom(WidgetRef ref, List<MovingItem> items) async {
    for (final item in items) {
      await ref.read(movingItemsProvider.notifier).packItem(item);
    }
  }
}

class _PackedTab extends StatelessWidget {
  final List<MovingItem> items;
  const _PackedTab({required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'No items packed yet',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
        ),
      );
    }

    // Group by box name
    final byBox = <String, List<MovingItem>>{};
    for (final item in items) {
      final box = item.boxName ?? 'No box';
      byBox.putIfAbsent(box, () => []).add(item);
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: byBox.entries.map((e) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
              child: Text(
                e.key.toUpperCase(),
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondary,
                    letterSpacing: 0.8),
              ),
            ),
            ...e.value.map((item) => _MovingItemTile(item: item, packed: true)),
          ],
        );
      }).toList(),
    );
  }
}

class _MovingItemTile extends ConsumerWidget {
  final MovingItem item;
  final bool packed;

  const _MovingItemTile({required this.item, this.packed = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => _showOptions(context, ref),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 4,
                offset: Offset(0, 1))
          ],
        ),
        child: Row(
          children: [
            Icon(
              packed ? Icons.check_box_outlined : Icons.check_box_outline_blank,
              color: packed ? AppTheme.primary : AppTheme.textSecondary,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.itemName,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: packed
                              ? AppTheme.textSecondary
                              : AppTheme.textPrimary,
                          decoration:
                              packed ? TextDecoration.lineThrough : null)),
                  if (item.boxName != null || item.destinationRoom != null)
                    Text(
                      [
                        if (item.boxName != null) 'Box: ${item.boxName}',
                        if (item.destinationRoom != null)
                          '→ ${item.destinationRoom}',
                      ].join(' | '),
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showOptions(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (_) => _ItemOptionsSheet(item: item, ref: ref),
    );
  }
}

class _ItemOptionsSheet extends StatefulWidget {
  final MovingItem item;
  final WidgetRef ref;
  const _ItemOptionsSheet({required this.item, required this.ref});

  @override
  State<_ItemOptionsSheet> createState() => _ItemOptionsSheetState();
}

class _ItemOptionsSheetState extends State<_ItemOptionsSheet> {
  late TextEditingController _boxCtrl;
  late TextEditingController _destCtrl;

  @override
  void initState() {
    super.initState();
    _boxCtrl = TextEditingController(text: widget.item.boxName ?? '');
    _destCtrl = TextEditingController(text: widget.item.destinationRoom ?? '');
  }

  @override
  void dispose() {
    _boxCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.item.itemName,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          TextField(
            controller: _boxCtrl,
            decoration: const InputDecoration(
                hintText: 'Box name (e.g. Box A)'),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _destCtrl,
            decoration: const InputDecoration(
                hintText: 'Destination room (optional)'),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 16),
          if (!widget.item.isPacked)
            ElevatedButton.icon(
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Mark as Packed'),
              onPressed: () async {
                await widget.ref.read(movingItemsProvider.notifier).packItem(
                      widget.item,
                      boxName: _boxCtrl.text.trim().isEmpty
                          ? null
                          : _boxCtrl.text.trim(),
                      destinationRoom: _destCtrl.text.trim().isEmpty
                          ? null
                          : _destCtrl.text.trim(),
                    );
                if (context.mounted) context.pop();
              },
            )
          else
            OutlinedButton(
              onPressed: () async {
                widget.item
                  ..boxName = _boxCtrl.text.trim().isEmpty
                      ? null
                      : _boxCtrl.text.trim()
                  ..destinationRoom = _destCtrl.text.trim().isEmpty
                      ? null
                      : _destCtrl.text.trim();
                await widget.ref
                    .read(movingItemsProvider.notifier)
                    .updateItem(widget.item);
                if (context.mounted) context.pop();
              },
              child: const Text('Update'),
            ),
          const SizedBox(height: 8),
          TextButton.icon(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            label: const Text('Remove from session',
                style: TextStyle(color: Colors.red)),
            onPressed: () async {
              await widget.ref
                  .read(movingItemsProvider.notifier)
                  .removeItem(widget.item.id);
              if (context.mounted) context.pop();
            },
          ),
        ],
      ),
    );
  }
}

class _AddMovingItemsSheet extends StatefulWidget {
  final WidgetRef ref;
  const _AddMovingItemsSheet({required this.ref});

  @override
  State<_AddMovingItemsSheet> createState() => _AddMovingItemsSheetState();
}

class _AddMovingItemsSheetState extends State<_AddMovingItemsSheet> {
  final Set<String> _selectedItemIds = {};
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final items = widget.ref.read(itemsProvider).valueOrNull ?? [];
    final rooms = widget.ref.read(roomsProvider).valueOrNull ?? [];
    final session = widget.ref.read(movingSessionProvider).valueOrNull;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Add Items to Moving Session',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.4,
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: items.length,
              itemBuilder: (_, i) {
                final item = items[i];
                final room = rooms
                    .where((r) => r.id == item.roomId)
                    .firstOrNull;
                final isSelected = _selectedItemIds.contains(item.id);
                return CheckboxListTile(
                  value: isSelected,
                  activeColor: AppTheme.primary,
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        _selectedItemIds.add(item.id);
                      } else {
                        _selectedItemIds.remove(item.id);
                      }
                    });
                  },
                  title: Text(item.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: room != null
                      ? Text(
                          room.name.toString(),
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary))
                      : null,
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _loading || _selectedItemIds.isEmpty
                ? null
                : () => _addItems(session?.id, items, rooms),
            child: _loading
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : Text('Add ${_selectedItemIds.length} item${_selectedItemIds.length == 1 ? '' : 's'}'),
          ),
        ],
      ),
    );
  }

  Future<void> _addItems(
      String? sessionId, dynamic items, dynamic rooms) async {
    if (sessionId == null) return;
    setState(() => _loading = true);
    final movingItems = _selectedItemIds.map((id) {
      final item = (items as List).firstWhere((i) => i.id == id);
      final room =
          (rooms as List).where((r) => r.id == item.roomId).firstOrNull;
      return MovingItem(
        id: _uuid.v4(),
        sessionId: sessionId,
        itemId: item.id as String,
        itemName: item.name as String,
        roomId: item.roomId as String,
        roomName: (room?.name ?? 'Unknown') as String,
      );
    }).toList();
    await widget.ref.read(movingItemsProvider.notifier).addItems(movingItems);
    if (mounted) context.pop();
  }
}
