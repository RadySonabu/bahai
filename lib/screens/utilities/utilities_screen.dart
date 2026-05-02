import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/shopping_list_provider.dart';
import '../../providers/lending_provider.dart';
import '../../providers/moving_provider.dart';
import '../../providers/home_task_provider.dart';
import '../../providers/chore_provider.dart';
import '../../providers/safety_provider.dart';

class UtilitiesScreen extends ConsumerWidget {
  const UtilitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shopping = ref.watch(shoppingListProvider).valueOrNull ?? [];
    final lending = ref.watch(lendingProvider).valueOrNull ?? [];
    final activeSession = ref.watch(movingSessionProvider).valueOrNull;
    final tasks = ref.watch(homeTaskProvider).valueOrNull ?? [];
    final choresDueToday = ref.watch(myChoresDueTodayCountProvider);
    final safetyAttention = ref.watch(safetyAttentionCountProvider);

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
          // ── Inventory Tools ──────────────────────────────
          _SectionHeader(label: 'Inventory Tools'),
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
            badge: activeLendingCount > 0
                ? '$activeLendingCount active'
                : null,
            badgeColor: Colors.orange,
            onTap: () => context.go('/utilities/lending'),
          ),
          const SizedBox(height: 12),
          _UtilityCard(
            icon: Icons.move_to_inbox_outlined,
            label: 'Moving Mode',
            badge: activeSession != null ? 'Active' : 'Inactive',
            badgeColor:
                activeSession != null ? AppTheme.primary : Colors.grey,
            onTap: () => context.go('/utilities/moving'),
          ),

          // ── Home Upkeep ──────────────────────────────────
          const SizedBox(height: 24),
          _SectionHeader(label: 'Home Upkeep'),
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
          const SizedBox(height: 12),
          _UtilityCard(
            icon: Icons.shield_outlined,
            label: 'Home Safety',
            badge: safetyAttention > 0 ? '$safetyAttention need attention' : null,
            badgeColor: safetyAttention > 0 ? Colors.red : AppTheme.primary,
            onTap: () => context.go('/utilities/safety'),
          ),

          // ── Household ────────────────────────────────────
          const SizedBox(height: 24),
          _SectionHeader(label: 'Household'),
          _UtilityCard(
            icon: Icons.cleaning_services_outlined,
            label: 'Chores',
            badge: choresDueToday > 0
                ? '$choresDueToday due today'
                : null,
            badgeColor: Colors.amber,
            onTap: () => context.go('/utilities/chores'),
          ),

          // ── Emergency ────────────────────────────────────
          const SizedBox(height: 24),
          _SectionHeader(
              label: 'Emergency', accent: Colors.red),
          _UtilityCard(
            icon: Icons.sos,
            label: 'Emergency Info',
            iconColor: Colors.red,
            borderColor: Colors.red.withValues(alpha: 0.3),
            onTap: () => context.push('/emergency'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final Color? accent;
  const _SectionHeader({required this.label, this.accent});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          if (accent != null)
            Container(
              width: 4,
              height: 18,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: accent ?? AppTheme.textSecondary,
              letterSpacing: 0.5,
            ),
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
  final Color? iconColor;
  final Color? borderColor;
  final VoidCallback onTap;

  const _UtilityCard({
    required this.icon,
    required this.label,
    this.badge,
    this.badgeColor = AppTheme.primary,
    this.iconColor,
    this.borderColor,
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
          border: borderColor != null
              ? Border.all(color: borderColor!)
              : null,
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
                  color: (iconColor ?? AppTheme.primary).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon,
                  color: iconColor ?? AppTheme.primary, size: 28),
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
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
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
            const Icon(Icons.chevron_right,
                color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}
