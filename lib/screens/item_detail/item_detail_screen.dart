import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/activity_log.dart';
import '../../data/models/item.dart';
import '../../data/models/location_history_entry.dart';
import '../../providers/floor_provider.dart';
import '../../providers/item_provider.dart';
import '../../providers/location_history_provider.dart';
import '../../providers/room_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/activity_log_service.dart';
import '../../shared/widgets/avatar_chip.dart';
import '../../shared/widgets/tag_chip.dart';

const _uuid = Uuid();

class ItemDetailScreen extends ConsumerStatefulWidget {
  final String itemId;
  const ItemDetailScreen({super.key, required this.itemId});

  @override
  ConsumerState<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends ConsumerState<ItemDetailScreen> {
  bool _historyExpanded = false;
  bool _showAllHistory = false;

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(itemsProvider).valueOrNull ?? [];
    final rooms = ref.watch(roomsProvider).valueOrNull ?? [];
    final floors = ref.watch(floorsProvider).valueOrNull ?? [];
    final users = ref.watch(usersProvider).valueOrNull ?? [];

    Item? item;
    try {
      item = items.firstWhere((i) => i.id == widget.itemId);
    } catch (_) {}

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Item')),
        body: const Center(child: Text('Item not found')),
      );
    }

    // Non-nullable capture for use inside closures (Dart can't promote
    // a mutable local variable inside async closures).
    final resolvedItem = item;

    final room = () {
      try {
        return rooms.firstWhere((r) => r.id == resolvedItem.roomId);
      } catch (_) {
        return null;
      }
    }();

    final floor = room == null
        ? null
        : () {
            try {
              return floors.firstWhere((f) => f.id == room.floorId);
            } catch (_) {
              return null;
            }
          }();

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        slivers: [
          // ── Full-bleed photo app bar ─────────────────────
          SliverAppBar(
            expandedHeight:
                item.photoPath != null && File(item.photoPath!).existsSync()
                    ? 280
                    : 120,
            pinned: true,
            backgroundColor: AppTheme.surface,
            leading: const BackButton(),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push('/item/${item!.id}/edit'),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () => _confirmDelete(context, ref, item!),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background:
                  item.photoPath != null && File(item.photoPath!).existsSync()
                      ? Image.file(
                          File(item.photoPath!),
                          fit: BoxFit.cover,
                          cacheWidth: 1080,
                        )
                      : Container(
                          color: AppTheme.chipBg,
                          child: const Center(
                            child: Icon(
                              Icons.inventory_2_outlined,
                              size: 64,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
            ),
          ),

          // ── Details ──────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              color: AppTheme.surface,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Location rows
                  _InfoRow(
                    icon: Icons.domain_outlined,
                    label: 'Floor',
                    value: floor?.name ?? '—',
                  ),
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.door_front_door_outlined,
                    label: 'Room',
                    value: room?.name ?? '—',
                    onTap: room == null
                        ? null
                        : () => context.push('/room/${room.id}'),
                  ),
                  const SizedBox(height: 10),

                  // 📍 I Found This Here button
                  OutlinedButton.icon(
                    onPressed: () => _showFoundHereSheet(
                      context: context,
                      item: item!,
                      currentRoom: room,
                      currentFloor: floor,
                      rooms: rooms,
                      floors: floors,
                    ),
                    icon: const Text('📍', style: TextStyle(fontSize: 15)),
                    label: const Text('I found this here'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.green[700],
                      side: BorderSide(color: Colors.green[400]!),
                      minimumSize: const Size.fromHeight(40),
                    ),
                  ),

                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.access_time_outlined,
                    label: 'Added',
                    value: _formatDate(item.createdAt),
                  ),

                  if (item.tags.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Tags',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children:
                          item.tags.map((t) => TagChip(label: t)).toList(),
                    ),
                  ],

                  // Quantity + consumption controls
                  if (item.quantity != null) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Quantity',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _QuantityControls(
                      item: resolvedItem,
                      onChanged: (newQty) async {
                        HapticFeedback.lightImpact();
                        final name = resolvedItem.name;
                        final threshold = resolvedItem.minQuantityThreshold;
                        final messenger = ScaffoldMessenger.of(context);
                        final saved = await ref
                            .read(itemsProvider.notifier)
                            .updateQuantity(resolvedItem.id, newQty);
                        if (!mounted) return;
                        if (saved == 0) {
                          messenger.showSnackBar(SnackBar(
                            content: Text(
                                '$name is out of stock — added to shopping list'),
                            backgroundColor: Colors.red[700],
                          ));
                        } else if (threshold != null &&
                            saved <= threshold) {
                          messenger.showSnackBar(SnackBar(
                            content: Text(
                                '$name is running low (x$saved left)'),
                            backgroundColor: Colors.amber[800],
                          ));
                        }
                      },
                      onUseCustom: () =>
                          _showUseCustomDialog(context, resolvedItem, ref),
                    ),
                  ],

                  // Expiry date
                  if (item.expiryDate != null) ...[
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.event_outlined,
                      label: 'Expires',
                      value: _formatDate(item.expiryDate!),
                    ),
                  ],

                  // Assigned to section
                  const SizedBox(height: 20),
                  const Text(
                    'Assigned to',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Builder(builder: (_) {
                    final currentItem = item;
                    final assignedUsers = users
                        .where(
                            (u) => currentItem!.assignedUserIds.contains(u.id))
                        .toList();
                    if (assignedUsers.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F0F0),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: const Text(
                          'Unassigned',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      );
                    }
                    return Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: assignedUsers
                          .map((u) => AvatarChip(
                                name: u.name,
                                colorHex: u.avatarColor,
                                showLabel: true,
                              ))
                          .toList(),
                    );
                  }),
                ],
              ),
            ),
          ),

          // ── Location History ────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              color: AppTheme.surface,
              margin: const EdgeInsets.only(top: 8),
              child: _LocationHistorySection(
                itemId: widget.itemId,
                expanded: _historyExpanded,
                showAll: _showAllHistory,
                onToggleExpand: () =>
                    setState(() => _historyExpanded = !_historyExpanded),
                onShowAll: () => setState(() => _showAllHistory = true),
              ),
            ),
          ),

          // ── Purchase Info ────────────────────────────────
          if (_hasPurchaseInfo(item))
            SliverToBoxAdapter(
              child: Container(
                color: AppTheme.surface,
                margin: const EdgeInsets.only(top: 8),
                child: ExpansionTile(
                  title: const Text('Purchase Info',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                  leading: const Icon(Icons.receipt_long_outlined,
                      color: AppTheme.primary),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        children: [
                          if (item.purchasePrice != null)
                            _InfoRow(
                              icon: Icons.attach_money,
                              label: 'Price',
                              value:
                                  '\$${item.purchasePrice!.toStringAsFixed(2)}',
                            ),
                          if (item.purchaseDate != null)
                            _InfoRow(
                              icon: Icons.shopping_bag_outlined,
                              label: 'Purchased',
                              value: _formatDate(item.purchaseDate!),
                            ),
                          if (item.serialNumber != null &&
                              item.serialNumber!.isNotEmpty)
                            _InfoRow(
                              icon: Icons.tag,
                              label: 'Serial No.',
                              value: item.serialNumber!,
                            ),
                          if (item.warrantyExpiryDate != null)
                            _InfoRow(
                              icon: Icons.verified_user_outlined,
                              label: 'Warranty',
                              value: _formatDate(item.warrantyExpiryDate!),
                            ),
                          if (item.receiptPhotoPath != null &&
                              File(item.receiptPhotoPath!).existsSync()) ...[
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                File(item.receiptPhotoPath!),
                                height: 150,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ── Edit button ──────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
              child: ElevatedButton.icon(
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit Item'),
                onPressed: () => context.push('/item/${item!.id}/edit'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── "I found this here" bottom sheet ──────────────────────

  void _showFoundHereSheet({
    required BuildContext context,
    required Item item,
    required dynamic currentRoom,
    required dynamic currentFloor,
    required List rooms,
    required List floors,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _FoundHereSheet(
        item: item,
        currentRoom: currentRoom,
        currentFloor: currentFloor,
        rooms: rooms,
        floors: floors,
        onConfirm: (newRoomId, newRoomName, newFloorId, newFloorName) async {
          Navigator.of(ctx).pop();
          final messenger = ScaffoldMessenger.of(context);
          await _saveFoundHere(
            item: item,
            newRoomId: newRoomId,
            newRoomName: newRoomName,
            newFloorId: newFloorId,
            newFloorName: newFloorName,
          );
          if (mounted) {
            messenger.showSnackBar(
              const SnackBar(content: Text('Location updated')),
            );
          }
        },
      ),
    );
  }

  Future<void> _saveFoundHere({
    required Item item,
    required String newRoomId,
    required String newRoomName,
    required String newFloorId,
    required String newFloorName,
  }) async {
    // Update item's room if it changed
    if (item.roomId != newRoomId) {
      final updated = item..roomId = newRoomId;
      await ref.read(itemsProvider.notifier).saveItem(updated);
    }

    // Log current user
    final currentUser = ref.read(activeUserProvider);

    // Save location entry
    final entry = LocationHistoryEntry(
      id: _uuid.v4(),
      itemId: item.id,
      floorId: newFloorId,
      floorName: newFloorName,
      roomId: newRoomId,
      roomName: newRoomName,
      movedByUserId: currentUser?.id,
      movedByUserName: currentUser?.name,
      source: LocationSource.manualReport,
      timestamp: DateTime.now(),
    );
    await ref
        .read(locationHistoryRepositoryProvider)
        .save(entry);

    // Activity log
    await ActivityLogService().log(
      action: ActivityAction.locationReported,
      entityType: EntityType.item,
      entityId: item.id,
      entityName: item.name,
      metadata: {'room': newRoomName, 'floor': newFloorName},
    );

    // Invalidate so location history section refreshes
    ref.invalidate(locationHistoryProvider(item.id));
  }

  // ── "Use Custom" dialog ──────────────────────────────────

  Future<void> _showUseCustomDialog(
      BuildContext context, Item item, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Use ${item.name}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Amount to use',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.remove_circle_outline),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim());
              if (v != null && v > 0) Navigator.of(ctx).pop(v);
            },
            child: const Text('Use'),
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    HapticFeedback.lightImpact();
    final messenger = ScaffoldMessenger.of(context);
    final itemName = item.name;
    final saved =
        await ref.read(itemsProvider.notifier).consume(item.id, result);
    if (!mounted) return;
    if (saved == 0) {
      messenger.showSnackBar(SnackBar(
        content: Text('$itemName is out of stock — added to shopping list'),
        backgroundColor: Colors.red[700],
      ));
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text('Used $result — x$saved remaining')),
      );
    }
  }

  // ── Helpers ──────────────────────────────────────────────

  bool _hasPurchaseInfo(Item item) {
    return item.purchasePrice != null ||
        item.purchaseDate != null ||
        (item.serialNumber != null && item.serialNumber!.isNotEmpty) ||
        item.warrantyExpiryDate != null ||
        (item.receiptPhotoPath != null &&
            File(item.receiptPhotoPath!).existsSync());
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Item item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text('Delete "${item.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => dialogContext.pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => dialogContext.pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ActivityLogService().log(
        action: ActivityAction.deleted,
        entityType: EntityType.item,
        entityId: item.id,
        entityName: item.name,
      );
      await ref.read(itemsProvider.notifier).delete(item.id);
      if (context.mounted) context.pop();
    }
  }
}

// ── Quantity Controls ────────────────────────────────────────────────────────

class _QuantityControls extends StatelessWidget {
  final Item item;
  final Future<void> Function(int) onChanged;
  final VoidCallback onUseCustom;

  const _QuantityControls({
    required this.item,
    required this.onChanged,
    required this.onUseCustom,
  });

  @override
  Widget build(BuildContext context) {
    final qty = item.quantity ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // −1
            OutlinedButton(
              onPressed: qty > 0 ? () => onChanged(qty - 1) : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.green[700],
                side: BorderSide(
                    color:
                        qty > 0 ? Colors.green[400]! : Colors.grey[300]!),
                minimumSize: const Size(48, 48),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Icon(Icons.remove),
            ),
            const SizedBox(width: 16),
            Text(
              '$qty',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(width: 16),
            // +1
            OutlinedButton(
              onPressed: () => onChanged(qty + 1),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.green[700],
                side: BorderSide(color: Colors.green[400]!),
                minimumSize: const Size(48, 48),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: onUseCustom,
          icon: const Icon(Icons.remove_circle_outline, size: 16),
          label: const Text('Use Custom Amount'),
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.textSecondary,
            visualDensity: VisualDensity.compact,
          ),
        ),
      ],
    );
  }
}

// ── Location History Section ─────────────────────────────────────────────────

class _LocationHistorySection extends ConsumerWidget {
  final String itemId;
  final bool expanded;
  final bool showAll;
  final VoidCallback onToggleExpand;
  final VoidCallback onShowAll;

  const _LocationHistorySection({
    required this.itemId,
    required this.expanded,
    required this.showAll,
    required this.onToggleExpand,
    required this.onShowAll,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final histAsync = ref.watch(locationHistoryProvider(itemId));

    return histAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (entries) {
        if (entries.isEmpty) return const SizedBox.shrink();
        final displayed =
            showAll ? entries : entries.take(10).toList();
        return ExpansionTile(
          leading: const Icon(Icons.history, color: AppTheme.primary),
          title: const Text(
            'Location History',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          initiallyExpanded: expanded,
          onExpansionChanged: (_) => onToggleExpand(),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...displayed
                      .map((e) => _HistoryEntry(entry: e)),
                  if (!showAll && entries.length > 10) ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: onShowAll,
                      child: Text(
                        'See all ${entries.length} entries →',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HistoryEntry extends StatelessWidget {
  final LocationHistoryEntry entry;
  const _HistoryEntry({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline dot
          Column(
            children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 3),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${entry.floorName} › ${entry.roomName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    // Source badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: _badgeColor(entry.source).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        entry.sourceBadge,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _badgeColor(entry.source),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _subtitle(entry),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _badgeColor(LocationSource src) {
    switch (src) {
      case LocationSource.creation:
        return Colors.blue;
      case LocationSource.autoEdit:
        return Colors.grey;
      case LocationSource.manualReport:
        return Colors.green;
    }
  }

  String _subtitle(LocationHistoryEntry e) {
    final relTime = _relativeTime(e.timestamp);
    if (e.movedByUserName != null) {
      return '${e.movedByUserName}  •  $relTime';
    }
    return relTime;
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}';
  }
}

// ── "I Found This Here" bottom sheet ────────────────────────────────────────

typedef _FoundCallback = void Function(
    String roomId, String roomName, String floorId, String floorName);

class _FoundHereSheet extends StatefulWidget {
  final Item item;
  final dynamic currentRoom;
  final dynamic currentFloor;
  final List rooms;
  final List floors;
  final _FoundCallback onConfirm;

  const _FoundHereSheet({
    required this.item,
    required this.currentRoom,
    required this.currentFloor,
    required this.rooms,
    required this.floors,
    required this.onConfirm,
  });

  @override
  State<_FoundHereSheet> createState() => _FoundHereSheetState();
}

class _FoundHereSheetState extends State<_FoundHereSheet> {
  bool _differentLocation = false;
  String? _selectedFloorId;
  String? _selectedRoomId;

  List get _filteredRooms => widget.rooms.where(
        (r) => _selectedFloorId == null || r.floorId == _selectedFloorId,
      ).toList();

  @override
  Widget build(BuildContext context) {
    final currentRoomName = widget.currentRoom?.name ?? '—';
    final currentFloorName = widget.currentFloor?.name ?? '—';

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '📍 I found this here',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 12),
          // Current location
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.chipBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    color: AppTheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  '$currentFloorName › $currentRoomName',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Is this where you found it?',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    // Confirm current location
                    widget.onConfirm(
                      widget.currentRoom?.id ?? widget.item.roomId,
                      currentRoomName,
                      widget.currentFloor?.id ?? '',
                      currentFloorName,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.green[700],
                    side: BorderSide(color: Colors.green[400]!),
                  ),
                  child: const Text('Yes, confirm'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      setState(() => _differentLocation = true),
                  child: const Text('No, pick location'),
                ),
              ),
            ],
          ),
          if (_differentLocation) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            const Text(
              'Pick location',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 8),
            // Floor dropdown
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Floor',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.domain_outlined),
              ),
              value: _selectedFloorId,
              items: widget.floors
                  .map<DropdownMenuItem<String>>(
                    (f) => DropdownMenuItem(
                      value: f.id as String,
                      child: Text(f.name as String),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() {
                _selectedFloorId = v;
                _selectedRoomId = null;
              }),
            ),
            const SizedBox(height: 12),
            // Room dropdown
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Room',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.door_front_door_outlined),
              ),
              value: _selectedRoomId,
              items: _filteredRooms
                  .map<DropdownMenuItem<String>>(
                    (r) => DropdownMenuItem(
                      value: r.id as String,
                      child: Text(r.name as String),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedRoomId = v),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _selectedRoomId == null
                    ? null
                    : () {
                        final room = widget.rooms.firstWhere(
                            (r) => r.id == _selectedRoomId);
                        final floor = widget.floors.firstWhere(
                          (f) => f.id == (room.floorId as String),
                          orElse: () => widget.floors.first,
                        );
                        widget.onConfirm(
                          room.id as String,
                          room.name as String,
                          floor.id as String,
                          floor.name as String,
                        );
                      },
                child: const Text('Confirm Location'),
              ),
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ── Shared helper widgets ────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.textSecondary),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14,
          ),
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color:
                  onTap != null ? AppTheme.primary : AppTheme.textPrimary,
              decoration:
                  onTap != null ? TextDecoration.underline : null,
              decorationColor: AppTheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}
