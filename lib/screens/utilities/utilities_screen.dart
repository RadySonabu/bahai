import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/shopping_list_provider.dart';
import '../../providers/lending_provider.dart';
import '../../providers/moving_provider.dart';
import '../../providers/home_task_provider.dart';

class UtilitiesScreen extends ConsumerWidget {
  const UtilitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shopping = ref.watch(shoppingListProvider).valueOrNull ?? [];
    final lending = ref.watch(lendingProvider).valueOrNull ?? [];
    final activeSession = ref.watch(movingSessionProvider).valueOrNull;
    final tasks = ref.watch(homeTaskProvider).valueOrNull ?? [];

    final uncheckedCount = shopping.where((s) => !s.isChecked).length;
    final activeLendingCount = lending.where((l) => !l.isReturned).length;
    final pendingTaskCount = tasks.where((t) => t.isActive).length;
    final overdueTaskCount = tasks.where((t) => t.isOverdue).length;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Utilities')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _UtilityCard(
            icon: Icons.shopping_cart_outlined,
            label: 'Shopping List',
            badge: uncheckedCount > 0 ? '$uncheckedCount' : null,
            badgeColor: AppTheme.primary,
            onTap: () => context.go('/utilities/shopping'),
          ),
          const SizedBox(height: 12),
          _UtilityCard(
            icon: Icons.handshake_outlined,
            label: 'Lending Tracker',
            badge:
                activeLendingCount > 0 ? '$activeLendingCount active' : null,
            badgeColor: Colors.orange,
            onTap: () => context.go('/utilities/lending'),
          ),
          const SizedBox(height: 12),
          _UtilityCard(
            icon: Icons.move_to_inbox_outlined,
            label: 'Moving Mode',
            badge: activeSession != null ? 'Active' : 'Inactive',
            badgeColor: activeSession != null ? AppTheme.primary : Colors.grey,
            onTap: () => context.go('/utilities/moving'),
          ),
          const SizedBox(height: 12),
          _UtilityCard(
            icon: Icons.task_alt_outlined,
            label: 'Home Tasks',
            badge: overdueTaskCount > 0
                ? '$overdueTaskCount overdue'
                : pendingTaskCount > 0
                    ? '$pendingTaskCount pending'
                    : null,
            badgeColor:
                overdueTaskCount > 0 ? Colors.red : AppTheme.primary,
            onTap: () => context.go('/utilities/tasks'),
          ),
        ],
      ),
    );
  }
}

class _UtilityCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? badge;
  final Color badgeColor;
  final VoidCallback onTap;

  const _UtilityCard({
    required this.icon,
    required this.label,
    this.badge,
    required this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 8,
                offset: Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: AppTheme.chipBg,
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: AppTheme.primary, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary),
              ),
            ),
            if (badge != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(100)),
                child: Text(
                  badge!,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
              ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}
