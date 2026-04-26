import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/item.dart';
import '../../providers/floor_provider.dart';
import '../../providers/room_provider.dart';
import '../../providers/item_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/activity_log_service.dart';
import '../../data/models/activity_log.dart';
import '../../shared/widgets/avatar_chip.dart';
import '../../shared/widgets/tag_chip.dart';

class ItemDetailScreen extends ConsumerWidget {
  final String itemId;
  const ItemDetailScreen({super.key, required this.itemId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(itemsProvider).valueOrNull ?? [];
    final rooms = ref.watch(roomsProvider).valueOrNull ?? [];
    final floors = ref.watch(floorsProvider).valueOrNull ?? [];
    final users = ref.watch(usersProvider).valueOrNull ?? [];

    Item? item;
    try {
      item = items.firstWhere((i) => i.id == itemId);
    } catch (_) {}

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Item')),
        body: const Center(child: Text('Item not found')),
      );
    }

    final room = () {
      try {
        return rooms.firstWhere((r) => r.id == item!.roomId);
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
            expandedHeight: item.photoPath != null &&
                    File(item.photoPath!).existsSync()
                ? 280
                : 120,
            pinned: true,
            backgroundColor: AppTheme.surface,
            leading: const BackButton(),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () =>
                    context.push('/item/${item!.id}/edit'),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () => _confirmDelete(context, ref, item!),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: item.photoPath != null &&
                      File(item.photoPath!).existsSync()
                  ? Image.file(
                      File(item.photoPath!),
                      fit: BoxFit.cover,
                      // Full-width hero — cap at 1080 px wide so a 12 MP
                      // photo doesn't sit fully decoded in RAM.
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

                  // Location row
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

                  // Quantity
                  if (item.quantity != null) ...[
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.format_list_numbered,
                      label: 'Quantity',
                      value: '${item.quantity}',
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
                        .where((u) =>
                            currentItem!.assignedUserIds.contains(u.id))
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
              color: onTap != null ? AppTheme.primary : AppTheme.textPrimary,
              decoration: onTap != null ? TextDecoration.underline : null,
              decorationColor: AppTheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}
