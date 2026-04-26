import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/floor.dart';
import '../../providers/home_screen_provider.dart';
import '../../services/home_screen_service.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeAsync = ref.watch(homeScreenProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Dashboard'),
        leading: const BackButton(),
      ),
      body: homeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (data) => RefreshIndicator(
          color: AppTheme.primary,
          onRefresh: () async => ref.invalidate(homeScreenProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              // ── Home Health ────────────────────────────────────
              _DashHealthCard(score: data.healthScore),
              const SizedBox(height: 16),

              // ── Home Insights ──────────────────────────────────
              _DashInsightsCard(insights: data.insights, floors: data.floors),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Health Card ─────────────────────────────────────────────────────────────

class _DashHealthCard extends StatelessWidget {
  final HealthScoreResult score;
  const _DashHealthCard({required this.score});

  @override
  Widget build(BuildContext context) {
    return _shell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(color: score.color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              const Text(
                'Home Health',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary),
              ),
              const Spacer(),
              // Score badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: score.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  '${score.score}/100',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: score.color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Label
          Text(
            score.label,
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: score.color),
          ),
          const SizedBox(height: 8),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: score.score / 100,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation(score.color),
              minHeight: 10,
            ),
          ),

          // Tips
          if (score.tips.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'SUGGESTIONS',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 8),
            ...score.tips.map((tip) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_outline,
                          color: AppTheme.primary, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tip.message,
                          style: const TextStyle(
                              fontSize: 13, color: AppTheme.textSecondary),
                        ),
                      ),
                    ],
                  ),
                )),
          ],

          // Criteria breakdown
          const SizedBox(height: 16),
          const Text(
            'HOW IT\'S CALCULATED',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 8),
          _CriteriaRow('Photos', '25%', 'Items with photos attached'),
          _CriteriaRow('Tags', '20%', 'Items with at least one tag'),
          _CriteriaRow('Quantity', '15%', 'Items with quantity tracked'),
          _CriteriaRow('Purchase Date', '15%', 'Items with purchase date set'),
          _CriteriaRow('Expiry Date', '15%', 'Items with expiry date set'),
          _CriteriaRow('Lendings', '5%', 'No overdue lending items'),
          _CriteriaRow('Stock', '5%', 'No out-of-stock items'),
        ],
      ),
    );
  }
}

class _CriteriaRow extends StatelessWidget {
  final String name;
  final String weight;
  final String description;
  const _CriteriaRow(this.name, this.weight, this.description);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.chipBg,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(weight,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary)),
                  Text(description,
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      );
}

// ── Insights Card ────────────────────────────────────────────────────────────

class _DashInsightsCard extends StatelessWidget {
  final InsightsData insights;
  final List<Floor> floors;
  const _DashInsightsCard({required this.insights, required this.floors});

  @override
  Widget build(BuildContext context) {
    return _shell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 8, height: 8,
                decoration: const BoxDecoration(
                    color: Color(0xFF8E24AA), shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              const Text(
                'Home Insights',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Stat tiles — 2-column grid
          _StatGrid(insights: insights, onRoomTap: (id) => context.push('/room/$id'), onItemTap: (id) => context.push('/item/$id')),

          // By-floor breakdown
          if (insights.itemsPerFloor.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'BY FLOOR',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 10),
            _FloorBreakdown(perFloor: insights.itemsPerFloor),
          ],
        ],
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  final InsightsData insights;
  final void Function(String roomId) onRoomTap;
  final void Function(String itemId) onItemTap;

  const _StatGrid(
      {required this.insights,
      required this.onRoomTap,
      required this.onItemTap});

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[];

    if (insights.totalValue != null) {
      tiles.add(_StatTile(
        icon: Icons.account_balance_wallet_outlined,
        iconColor: const Color(0xFF00B14F),
        label: 'Total Value',
        value: NumberFormat.currency(symbol: '₱', decimalDigits: 0)
            .format(insights.totalValue!),
      ));
    }

    if (insights.mostStockedRoom != null) {
      tiles.add(_StatTile(
        icon: Icons.door_front_door_outlined,
        iconColor: const Color(0xFF0091EA),
        label: 'Most Stocked',
        value: insights.mostStockedRoom!.name,
        sub: '${insights.mostStockedRoomCount} items',
        onTap: () => onRoomTap(insights.mostStockedRoom!.id),
      ));
    }

    if (insights.lastModifiedItem != null) {
      final item = insights.lastModifiedItem!;
      final diff = DateTime.now().difference(item.updatedAt);
      final rel = diff.inMinutes < 60
          ? '${diff.inMinutes}m ago'
          : diff.inHours < 24
              ? '${diff.inHours}h ago'
              : diff.inDays == 1
                  ? 'Yesterday'
                  : '${diff.inDays}d ago';
      tiles.add(_StatTile(
        icon: Icons.edit_outlined,
        iconColor: const Color(0xFFFF6D00),
        label: 'Last Modified',
        value: item.name,
        sub: rel,
        onTap: () => onItemTap(item.id),
      ));
    }

    if (tiles.isEmpty) return const SizedBox.shrink();

    // Wrap into rows of 2
    final rows = <Widget>[];
    for (int i = 0; i < tiles.length; i += 2) {
      rows.add(Row(
        children: [
          Expanded(child: tiles[i]),
          const SizedBox(width: 10),
          if (i + 1 < tiles.length)
            Expanded(child: tiles[i + 1])
          else
            const Expanded(child: SizedBox()),
        ],
      ));
      if (i + 2 < tiles.length) rows.add(const SizedBox(height: 10));
    }

    return Column(children: rows);
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String? sub;
  final VoidCallback? onTap;

  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.sub,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: iconColor.withValues(alpha: 0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
            if (sub != null) ...[
              const SizedBox(height: 2),
              Text(sub!,
                  style: const TextStyle(
                      fontSize: 11, color: AppTheme.textSecondary)),
            ],
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _FloorBreakdown extends StatelessWidget {
  final List<FloorItemCount> perFloor;
  const _FloorBreakdown({required this.perFloor});

  @override
  Widget build(BuildContext context) {
    final max = perFloor.isEmpty
        ? 1
        : perFloor.map((f) => f.count).reduce((a, b) => a > b ? a : b);

    return Column(
      children: perFloor.map((fc) {
        final pct = max == 0 ? 0.0 : fc.count / max;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(fc.floor.name,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary)),
                ),
                Text('${fc.count} items',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary)),
              ]),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: LinearProgressIndicator(
                  value: pct,
                  backgroundColor: Colors.grey[200],
                  valueColor:
                      const AlwaysStoppedAnimation(AppTheme.primary),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

// ── Shared shell ─────────────────────────────────────────────────────────────

Widget _shell({required Widget child}) => Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: child,
    );
