import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/activity_log.dart';
import '../../providers/activity_log_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/permission_service.dart';
import '../../shared/widgets/avatar_chip.dart';

class ActivityLogScreen extends ConsumerWidget {
  const ActivityLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(activityLogsProvider);
    final activeUser = ref.watch(activeUserProvider);
    final canClear =
        PermissionService.can(UserAction.clearActivityLog, activeUser);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Activity'),
        actions: [
          if (canClear)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Clear all',
              onPressed: () => _confirmClear(context, ref),
            ),
          IconButton(
            icon: const Icon(Icons.refresh_outlined),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(activityLogsProvider.notifier).refresh(),
          ),
        ],
      ),
      body: logsAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (logs) {
          if (logs.isEmpty) {
            return const _EmptyState();
          }
          final grouped = _groupByDate(logs);
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: grouped.length,
            itemBuilder: (context, i) {
              final section = grouped[i];
              return _DateGroup(label: section.label, logs: section.logs);
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Activity Log'),
        content: const Text(
            'This will permanently delete all activity history. Continue?'),
        actions: [
          TextButton(
            onPressed: () => dialogContext.pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => dialogContext.pop(true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(activityLogsProvider.notifier).clearAll();
    }
  }

  List<_DateSection> _groupByDate(List<ActivityLog> logs) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final Map<String, List<ActivityLog>> groups = {};
    for (final log in logs) {
      final logDay = DateTime(
          log.timestamp.year, log.timestamp.month, log.timestamp.day);
      String label;
      if (logDay == today) {
        label = 'Today';
      } else if (logDay == yesterday) {
        label = 'Yesterday';
      } else {
        label = 'Earlier';
      }
      groups.putIfAbsent(label, () => []).add(log);
    }

    final order = ['Today', 'Yesterday', 'Earlier'];
    return order
        .where((k) => groups.containsKey(k))
        .map((k) => _DateSection(label: k, logs: groups[k]!))
        .toList();
  }
}

class _DateSection {
  final String label;
  final List<ActivityLog> logs;
  const _DateSection({required this.label, required this.logs});
}

class _DateGroup extends StatelessWidget {
  final String label;
  final List<ActivityLog> logs;
  const _DateGroup({required this.label, required this.logs});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
        ),
        ...logs.map((log) => _LogTile(log: log)),
      ],
    );
  }
}

class _LogTile extends StatelessWidget {
  final ActivityLog log;
  const _LogTile({required this.log});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AvatarChip(
            name: log.userName,
            colorHex: log.userAvatarColor,
            small: false,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _describeAction(log),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _relativeTime(log.timestamp),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          _entityTypeIcon(log.entityType),
        ],
      ),
    );
  }

  String _describeAction(ActivityLog log) {
    final name = log.userName;
    final entity = log.entityName;
    switch (log.action) {
      case ActivityAction.added:
        return '$name added $entity';
      case ActivityAction.edited:
        return '$name edited $entity';
      case ActivityAction.deleted:
        return '$name deleted $entity';
      case ActivityAction.assigned:
        return '$name assigned $entity';
      case ActivityAction.unassigned:
        return '$name unassigned $entity';
      case ActivityAction.memberAdded:
        return '$name added $entity as a member';
      case ActivityAction.memberRemoved:
        return '$name removed $entity from the household';
      case ActivityAction.roleChanged:
        return "$name changed $entity's role";
      case ActivityAction.calibrated:
        return '$name calibrated $entity';
      case ActivityAction.settingChanged:
        return '$name changed a setting';
      case ActivityAction.shoppingListItemAdded:
        return '$name added $entity to shopping list';
      case ActivityAction.itemLentOut:
        return '$name lent out $entity';
      case ActivityAction.itemReturned:
        return '$name returned $entity';
      case ActivityAction.movingSessionStarted:
        return '$name started moving session: $entity';
      case ActivityAction.movingSessionEnded:
        return '$name ended moving session: $entity';
      case ActivityAction.itemPacked:
        return '$name packed $entity';
      case ActivityAction.consumed:
        final amount = log.metadata['amount'];
        return '$name used ${amount != null ? '$amount of ' : ''}$entity';
      case ActivityAction.locationReported:
        final room = log.metadata['room'];
        return room != null
            ? '$name reported $entity in $room'
            : '$name reported location of $entity';
      case ActivityAction.choreCompleted:
        final pts = log.metadata['points'];
        return pts != null
            ? '$name completed $entity (+$pts pts)'
            : '$name completed $entity';
      case ActivityAction.choreReassigned:
        final to = log.metadata['assigneeName'];
        return to != null
            ? '$name reassigned $entity to $to'
            : '$name reassigned $entity';
      case ActivityAction.choreCreated:
        return '$name created chore: $entity';
      case ActivityAction.safetyItemChecked:
        return '$name checked $entity';
      case ActivityAction.safetyItemStatusChanged:
        final status = log.metadata['status'];
        return status != null
            ? '$name marked $entity as $status'
            : '$name updated status of $entity';
      case ActivityAction.emergencyInfoUpdated:
        return '$name updated emergency info';
    }
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes} min ago';
    if (diff.inDays < 1) return '${diff.inHours} hr ago';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}';
  }

  Widget _entityTypeIcon(EntityType type) {
    IconData icon;
    switch (type) {
      case EntityType.item:
        icon = Icons.inventory_2_outlined;
      case EntityType.room:
        icon = Icons.door_front_door_outlined;
      case EntityType.floor:
        icon = Icons.domain_outlined;
      case EntityType.member:
        icon = Icons.person_outline;
      case EntityType.setting:
        icon = Icons.settings_outlined;
      case EntityType.shoppingList:
        icon = Icons.shopping_cart_outlined;
      case EntityType.lending:
        icon = Icons.handshake_outlined;
      case EntityType.movingSession:
        icon = Icons.move_to_inbox_outlined;
      case EntityType.chore:
        icon = Icons.cleaning_services_outlined;
      case EntityType.safetyItem:
        icon = Icons.shield_outlined;
      case EntityType.emergencyInfo:
        icon = Icons.sos;
    }
    return Icon(icon, size: 16, color: AppTheme.textSecondary);
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text(
            'No activity yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Actions like adding items and rooms\nwill appear here.',
            textAlign: TextAlign.center,
            style:
                TextStyle(fontSize: 14, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}
