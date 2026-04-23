import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/item.dart';
import '../../providers/floor_provider.dart';
import '../../providers/room_provider.dart';
import '../../providers/item_provider.dart';
import '../../shared/widgets/tag_chip.dart';

class ItemDetailScreen extends ConsumerWidget {
  final String itemId;
  const ItemDetailScreen({super.key, required this.itemId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(itemsProvider).valueOrNull ?? [];
    final rooms = ref.watch(roomsProvider).valueOrNull ?? [];
    final floors = ref.watch(floorsProvider).valueOrNull ?? [];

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
      builder: (_) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text('Delete "${item.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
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
