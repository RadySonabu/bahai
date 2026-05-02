import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/floor.dart';
import '../../data/models/item.dart';
import '../../data/models/lending_entry.dart';
import '../../data/models/moving_item.dart';
import '../../data/models/moving_session.dart';
import '../../data/models/room.dart';
import '../../providers/altitude_provider.dart';
import '../../providers/floor_provider.dart';
import '../../providers/item_provider.dart';
import '../../providers/lending_provider.dart';
import '../../providers/moving_provider.dart';
import '../../providers/room_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/home_screen_provider.dart';
import '../../providers/home_task_provider.dart';
import '../../services/home_screen_service.dart';
import '../../data/models/home_task.dart';
import '../../providers/lan_sync_provider.dart';
import '../../providers/chore_provider.dart';
import '../../providers/safety_provider.dart';
import '../../providers/emergency_provider.dart';
import '../../screens/sync/sync_status_sheet.dart';
import '../../shared/widgets/avatar_chip.dart';
import '../../shared/widgets/moving_mode_banner.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  bool _fabOpen = false;
  late final AnimationController _fabController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fabController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(homeScreenProvider);
    }
  }

  void _toggleFab() {
    setState(() => _fabOpen = !_fabOpen);
    _fabOpen ? _fabController.forward() : _fabController.reverse();
  }

  void _closeFab() {
    if (!_fabOpen) return;
    setState(() => _fabOpen = false);
    _fabController.reverse();
  }

  void _navigateFromFab(String route) {
    _closeFab();
    Future.delayed(const Duration(milliseconds: 160), () {
      if (mounted) context.push(route);
    });
  }

  @override
  Widget build(BuildContext context) {
    final homeAsync = ref.watch(homeScreenProvider);
    final fabData = homeAsync.valueOrNull;

    return Scaffold(
      backgroundColor: AppTheme.background,
      floatingActionButton: fabData == null
          ? null
          : _SpeedDialFab(
              isOpen: _fabOpen,
              onToggle: _toggleFab,
              onNavigate: _navigateFromFab,
              actions: fabData.quickActions,
              hasActiveSession: fabData.activeMovingSession != null,
              animation: _fabController,
            ),
      appBar: AppBar(
        leading: const _ProfileSwitcher(),
        leadingWidth: 140,
        title: const _AppBarTitle(),
        titleSpacing: 0,
        actions: [
          // SOS button — always visible, one tap to Emergency Info
          IconButton(
            icon: const Icon(Icons.sos, color: Colors.red),
            tooltip: 'Emergency Info',
            onPressed: () => context.push('/emergency'),
          ),
          const SyncStatusIcon(),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: () async {
          ref.invalidate(homeScreenProvider);
          ref.invalidate(itemsProvider);
          ref.invalidate(roomsProvider);
          ref.invalidate(floorsProvider);
          ref.invalidate(usersProvider);
          ref.invalidate(lendingProvider);
          ref.invalidate(movingSessionProvider);
        },
        child: homeAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (data) => NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n is ScrollStartNotification && _fabOpen) _closeFab();
              return false;
            },
            child: CustomScrollView(
            slivers: [
              // Moving Mode Banner
              const SliverToBoxAdapter(child: MovingModeBanner()),

              // Sorted Card Feed
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildListDelegate(
                    _buildSortedCards(data, context),
                  ),
                ),
              ),
            ],
            ), // CustomScrollView
          ), // NotificationListener
        ),
      ), // RefreshIndicator
          // Dismissal overlay — absorbs taps behind the open FAB
          IgnorePointer(
            ignoring: !_fabOpen,
            child: AnimatedOpacity(
              opacity: _fabOpen ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: GestureDetector(
                onTap: _closeFab,
                behavior: HitTestBehavior.opaque,
                child: Container(color: Colors.black.withValues(alpha: 0.35)),
              ),
            ),
          ),
        ], // Stack children
      ), // Stack
    );
  }

  List<Widget> _buildSortedCards(HomeScreenData data, BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final cards = <HomeCard>[];

    // Expiry Alerts
    if (data.expiringItems.isNotEmpty && data.cardVisibility.showExpiry) {
      final hasUrgent = data.expiringItems.any((i) {
        final expiry = DateTime(i.expiryDate!.year, i.expiryDate!.month, i.expiryDate!.day);
        return expiry.difference(today).inDays <= 7;
      });
      cards.add(HomeCard(
        type: HomeCardType.expiryAlerts,
        urgencyScore: hasUrgent ? 90 : 70,
      ));
    }

    // Warranty Alerts
    if (data.warrantyItems.isNotEmpty && data.cardVisibility.showWarranty) {
      cards.add(HomeCard(type: HomeCardType.warrantyAlerts, urgencyScore: 60));
    }

    // Overdue Lendings
    if (data.overdueLeadings.isNotEmpty && data.cardVisibility.showLending) {
      cards.add(HomeCard(type: HomeCardType.overdueLeadings, urgencyScore: 100));
    }

    // Stock Alerts
    if ((data.outOfStockItems.isNotEmpty || data.lowStockItems.isNotEmpty) &&
        data.cardVisibility.showStock) {
      cards.add(HomeCard(
        type: HomeCardType.stockAlerts,
        urgencyScore: data.outOfStockItems.isNotEmpty ? 85 : 50,
      ));
    }

    // Moving Progress
    if (data.activeMovingSession != null) {
      cards.add(HomeCard(type: HomeCardType.movingProgress, urgencyScore: 40));
    }

    // Tasks
    final tasks = ref.watch(homeTaskProvider).valueOrNull ?? [];
    final activeTasks = tasks.where((t) => t.isActive).toList();
    final overdueTasks = tasks.where((t) => t.isOverdue).toList();
    if (tasks.isNotEmpty) {
      cards.add(HomeCard(
        type: HomeCardType.tasks,
        urgencyScore: overdueTasks.isNotEmpty ? 88 : activeTasks.isNotEmpty ? 35 : 10,
      ));
    }

    // Home Safety
    final safetyItems = ref.watch(safetyProvider).valueOrNull ?? [];
    if (safetyItems.isNotEmpty) {
      final attentionCount = safetyItems.where((i) => i.needsAttention).length;
      cards.add(HomeCard(
        type: HomeCardType.homeSafety,
        urgencyScore: attentionCount > 0 ? 72 : 15,
      ));
    }

    // Chore Leaderboard (only if 2+ members and completions exist)
    final choreScores = ref.watch(choreScoresProvider).valueOrNull ?? [];
    if (data.totalUsers >= 2 && choreScores.isNotEmpty) {
      cards.add(HomeCard(type: HomeCardType.choreLeaderboard, urgencyScore: 25));
    }

    // Emergency Info setup nudge
    final emergencyInfo = ref.watch(emergencyInfoProvider).valueOrNull;
    if (emergencyInfo == null || !emergencyInfo.isMinimallyFilled) {
      cards.add(HomeCard(type: HomeCardType.emergencyInfoSetup, urgencyScore: 35));
    }

    cards.sort((a, b) => b.urgencyScore.compareTo(a.urgencyScore));

    final widgets = <Widget>[];

    // Conflict banner — always first if present (urgency 95 > everything)
    final conflictCount = ref.watch(conflictCountProvider);
    if (conflictCount > 0) {
      widgets.add(_SyncConflictBanner(count: conflictCount));
    }
    for (int i = 0; i < cards.length; i++) {
      widgets.add(_buildCardWidget(cards[i], data, context));
      if (i < cards.length - 1) {
        widgets.add(const SizedBox(height: 12));
      }
    }
    return widgets;
  }

  Widget _buildCardWidget(HomeCard card, HomeScreenData data, BuildContext context) {
    switch (card.type) {
      case HomeCardType.quickActions:
        return _QuickActionsCard(
          actions: data.quickActions,
          hasActiveSession: data.activeMovingSession != null,
        );
      // Moved to Dashboard — never rendered on home feed
      case HomeCardType.recentlyAdded:
      case HomeCardType.healthScore:
      case HomeCardType.insights:
        return const SizedBox.shrink();
      case HomeCardType.expiryAlerts:
        return _ExpiryAlertsCard(items: data.expiringItems, rooms: data.rooms);
      case HomeCardType.warrantyAlerts:
        return _WarrantyAlertsCard(items: data.warrantyItems, rooms: data.rooms);
      case HomeCardType.overdueLeadings:
        return _OverdueLendingsCard(entries: data.overdueLeadings);
      case HomeCardType.stockAlerts:
        return _StockAlertsCard(
          outOfStock: data.outOfStockItems,
          lowStock: data.lowStockItems,
          rooms: data.rooms,
        );
      case HomeCardType.movingProgress:
        return _MovingProgressCard(
          session: data.activeMovingSession!,
          items: data.movingItems,
        );
      case HomeCardType.tasks:
        return const _TasksHomeCard();
      case HomeCardType.homeSafety:
        return const _SafetyHomeCard();
      case HomeCardType.choreLeaderboard:
        return const _ChoreLeaderboardHomeCard();
      case HomeCardType.emergencyInfoSetup:
        return const _EmergencyInfoSetupCard();
    }
  }
}

// ── Card shell decorator ───────────────────────────────────────────────────

Widget _cardShell({required Widget child}) {
  return Container(
    decoration: BoxDecoration(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2)),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: child,
    ),
  );
}

Widget _cardHeader(String title, Color dotColor) {
  return Row(
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
      ),
      const SizedBox(width: 8),
      Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: AppTheme.textPrimary,
        ),
      ),
    ],
  );
}

// ── Quick Actions Card ─────────────────────────────────────────────────────

class _QuickActionsCard extends StatelessWidget {
  final List<QuickActionItem> actions;
  final bool hasActiveSession;

  const _QuickActionsCard({
    required this.actions,
    required this.hasActiveSession,
  });

  @override
  Widget build(BuildContext context) {
    final enabledActions = actions.where((a) => a.enabled).toList();
    return _cardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: enabledActions.map((action) {
              return _QuickActionButton(
                action: action,
                hasActiveSession: hasActiveSession,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final QuickActionItem action;
  final bool hasActiveSession;

  const _QuickActionButton({
    required this.action,
    required this.hasActiveSession,
  });

  @override
  Widget build(BuildContext context) {
    final (icon, label, route) = _actionData(action.type, hasActiveSession);
    return GestureDetector(
      onTap: () => context.push(route),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppTheme.chipBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppTheme.primary, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  (IconData, String, String) _actionData(QuickActionType type, bool hasActive) {
    switch (type) {
      case QuickActionType.addItem:
        return (Icons.add_box, 'Add Item', '/item/add');
      case QuickActionType.shoppingList:
        return (Icons.shopping_cart_outlined, 'Shopping List', '/utilities/shopping');
      case QuickActionType.lendItem:
        return (Icons.handshake_outlined, 'Lend Item', '/utilities/lending');
      case QuickActionType.startPacking:
        return (
          Icons.inventory_2_outlined,
          hasActive ? 'View Packing' : 'Start Packing',
          '/utilities/moving',
        );
      case QuickActionType.useItem:
        return (Icons.remove_circle_outline, 'Use Item', '/search');
    }
  }
}

// ── Speed Dial FAB ─────────────────────────────────────────────────────────

class _SpeedDialFab extends StatelessWidget {
  final bool isOpen;
  final VoidCallback onToggle;
  final void Function(String route) onNavigate;
  final List<QuickActionItem> actions;
  final bool hasActiveSession;
  final Animation<double> animation;

  const _SpeedDialFab({
    required this.isOpen,
    required this.onToggle,
    required this.onNavigate,
    required this.actions,
    required this.hasActiveSession,
    required this.animation,
  });

  (IconData, String, String) _actionData(QuickActionType type) {
    switch (type) {
      case QuickActionType.addItem:
        return (Icons.add_box_outlined, 'Add Item', '/item/add');
      case QuickActionType.shoppingList:
        return (Icons.shopping_cart_outlined, 'Shopping List', '/utilities/shopping');
      case QuickActionType.lendItem:
        return (Icons.handshake_outlined, 'Lend Item', '/utilities/lending');
      case QuickActionType.startPacking:
        return (
          Icons.inventory_2_outlined,
          hasActiveSession ? 'View Packing' : 'Start Packing',
          '/utilities/moving',
        );
      case QuickActionType.useItem:
        return (Icons.remove_circle_outline, 'Use Item', '/search');
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabledActions = actions.where((a) => a.enabled).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Action rows — staggered above the main FAB
        ...List.generate(enabledActions.length, (i) {
          final reversedIndex = enabledActions.length - 1 - i;
          final item = enabledActions[reversedIndex];
          final (icon, label, route) = _actionData(item.type);

          // Stagger each action so they animate in sequence
          final start = (reversedIndex / enabledActions.length) * 0.6;
          final end = start + 0.4;
          final interval = CurvedAnimation(
            parent: animation,
            curve: Interval(start, end, curve: Curves.easeOutCubic),
          );

          return _FabActionRow(
            icon: icon,
            label: label,
            animation: interval,
            onTap: () => onNavigate(route),
          );
        }),
        const SizedBox(height: 8),
        // Main toggle FAB
        FloatingActionButton(
          onPressed: onToggle,
          backgroundColor: AppTheme.primary,
          elevation: isOpen ? 6 : 4,
          child: AnimatedRotation(
            turns: isOpen ? 0.125 : 0.0, // 45° = 0.125 turns
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeInOut,
            child: const Icon(Icons.add, color: Colors.white, size: 28),
          ),
        ),
      ],
    );
  }
}

class _FabActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Animation<double> animation;
  final VoidCallback onTap;

  const _FabActionRow({
    required this.icon,
    required this.label,
    required this.animation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Opacity(
          opacity: animation.value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - animation.value)),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Label pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Mini FAB
            FloatingActionButton.small(
              heroTag: label,
              onPressed: onTap,
              backgroundColor: AppTheme.primary,
              elevation: 3,
              child: Icon(icon, color: Colors.white, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Expiry Alerts Card ─────────────────────────────────────────────────────

class _ExpiryAlertsCard extends StatelessWidget {
  final List<Item> items;
  final List<Room> rooms;

  const _ExpiryAlertsCard({required this.items, required this.rooms});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return _cardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader('Expiring Soon', Colors.red),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: items.map((item) {
                final expiry = DateTime(
                    item.expiryDate!.year, item.expiryDate!.month, item.expiryDate!.day);
                final days = expiry.difference(today).inDays;
                final isUrgent = days <= 7;
                final bgColor = isUrgent ? Colors.red[50]! : Colors.amber[50]!;
                final borderColor = isUrgent ? Colors.red[300]! : Colors.amber[300]!;
                final daysLabel = days < 0
                    ? 'Expired ${-days}d ago'
                    : days == 0
                        ? 'Expires today'
                        : 'In $days days';
                return GestureDetector(
                  onTap: () => context.push('/item/${item.id}'),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          daysLabel,
                          style: TextStyle(
                            fontSize: 11,
                            color: isUrgent ? Colors.red[700] : Colors.amber[800],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => context.push('/search'),
            child: Text(
              '${items.length} item${items.length == 1 ? '' : 's'} expiring  •  View all →',
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Warranty Alerts Card ───────────────────────────────────────────────────

class _WarrantyAlertsCard extends StatelessWidget {
  final List<Item> items;
  final List<Room> rooms;

  const _WarrantyAlertsCard({required this.items, required this.rooms});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return _cardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader('Warranties Expiring', Colors.amber),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: items.map((item) {
                final warranty = DateTime(
                    item.warrantyExpiryDate!.year,
                    item.warrantyExpiryDate!.month,
                    item.warrantyExpiryDate!.day);
                final days = warranty.difference(today).inDays;
                final isUrgent = days <= 30;
                final bgColor = isUrgent ? Colors.red[50]! : Colors.amber[50]!;
                final borderColor = isUrgent ? Colors.red[300]! : Colors.amber[300]!;
                final daysLabel = days < 0
                    ? 'Expired'
                    : days == 0
                        ? 'Expires today'
                        : '$days days left';
                return GestureDetector(
                  onTap: () => context.push('/item/${item.id}'),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          daysLabel,
                          style: TextStyle(
                            fontSize: 11,
                            color: isUrgent ? Colors.red[700] : Colors.amber[800],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => context.push('/search'),
            child: Text(
              '${items.length} warrant${items.length == 1 ? 'y' : 'ies'} expiring  •  View all →',
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Overdue Lendings Card ──────────────────────────────────────────────────

class _OverdueLendingsCard extends StatelessWidget {
  final List<LendingEntry> entries;

  const _OverdueLendingsCard({required this.entries});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final displayEntries = entries.take(3).toList();

    return _cardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader('Overdue Lendings', Colors.red),
          const SizedBox(height: 12),
          ...displayEntries.map((entry) {
            final overdueDays = today.difference(entry.dueDate!).inDays;
            return GestureDetector(
              onTap: () => context.push('/utilities/lending/${entry.id}'),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.borrowerName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            entry.itemName,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red[50],
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: Colors.red[300]!),
                      ),
                      child: Text(
                        '$overdueDays d overdue',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.red[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          if (entries.length > 3) ...[
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => context.push('/utilities/lending'),
              child: Text(
                'See all (${entries.length})',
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
    );
  }
}

// ── Stock Alerts Card ──────────────────────────────────────────────────────

class _StockAlertsCard extends ConsumerStatefulWidget {
  final List<Item> outOfStock;
  final List<Item> lowStock;
  final List<Room> rooms;

  const _StockAlertsCard({
    required this.outOfStock,
    required this.lowStock,
    required this.rooms,
  });

  @override
  ConsumerState<_StockAlertsCard> createState() => _StockAlertsCardState();
}

class _StockAlertsCardState extends ConsumerState<_StockAlertsCard> {
  // itemId → new restock qty (pending before Save is tapped)
  final Map<String, int> _restockQty = {};
  String? _restockingItemId;

  @override
  Widget build(BuildContext context) {
    final dotColor =
        widget.outOfStock.isNotEmpty ? Colors.red : Colors.amber;
    final combined = [
      ...widget.outOfStock.map((i) => (i, true)),
      ...widget.lowStock.map((i) => (i, false)),
    ].take(5).toList();

    return _cardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardHeader('Stock Alerts', dotColor),
          const SizedBox(height: 12),
          ...combined.map(((Item, bool) pair) {
            final item = pair.$1;
            final isOut = pair.$2;
            final room = widget.rooms
                .where((r) => r.id == item.roomId)
                .firstOrNull;
            final isRestocking = _restockingItemId == item.id;
            final currentRestock =
                _restockQty[item.id] ?? (item.quantity ?? 0);

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => context.push('/item/${item.id}'),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              if (room != null)
                                Text(
                                  room.name,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // Status badge
                        if (!isRestocking)
                          _StockBadge(isOut: isOut, qty: item.quantity),
                        const SizedBox(width: 8),
                        // Quick Restock button
                        if (!isRestocking)
                          GestureDetector(
                            onTap: () => setState(() {
                              _restockingItemId = item.id;
                              _restockQty[item.id] = item.quantity ?? 0;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.green[50],
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(
                                    color: Colors.green[300]!),
                              ),
                              child: Text(
                                'Restock',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.green[700],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Inline restock stepper
                  if (isRestocking) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        // Stepper
                        _MiniStepper(
                          value: currentRestock,
                          onDecrement: currentRestock > 0
                              ? () => setState(() =>
                                  _restockQty[item.id] = currentRestock - 1)
                              : null,
                          onIncrement: () => setState(
                              () => _restockQty[item.id] = currentRestock + 1),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () =>
                              setState(() => _restockingItemId = null),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 4),
                        FilledButton(
                          onPressed: () => _saveRestock(item, currentRestock),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.green[600],
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Save'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }),
          if (widget.outOfStock.length + widget.lowStock.length > 5) ...[
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => context.push('/search'),
              child: const Text(
                'See all →',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _saveRestock(Item item, int newQty) async {
    setState(() => _restockingItemId = null);
    await ref.read(itemsProvider.notifier).updateQuantity(item.id, newQty);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Restocked ${item.name} (x$newQty)'),
        backgroundColor: Colors.green[700],
      ),
    );
  }
}

class _StockBadge extends StatelessWidget {
  final bool isOut;
  final int? qty;

  const _StockBadge({required this.isOut, this.qty});

  @override
  Widget build(BuildContext context) {
    if (isOut) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.red[50],
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: Colors.red[300]!),
        ),
        child: Text(
          'Out of stock',
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.red[700]),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.amber[50],
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: Colors.amber[300]!),
      ),
      child: Text(
        'x${qty ?? 0}',
        style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.amber[800]),
      ),
    );
  }
}

class _MiniStepper extends StatelessWidget {
  final int value;
  final VoidCallback? onDecrement;
  final VoidCallback onIncrement;

  const _MiniStepper({
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _stepBtn(Icons.remove, onDecrement),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            '$value',
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary),
          ),
        ),
        _stepBtn(Icons.add, onIncrement),
      ],
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback? onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: onTap != null ? AppTheme.chipBg : Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: onTap != null ? Colors.grey[300]! : Colors.grey[200]!),
          ),
          child: Icon(icon,
              size: 16,
              color: onTap != null ? AppTheme.primary : Colors.grey[300]),
        ),
      );
}

// ── Moving Progress Card ───────────────────────────────────────────────────

class _MovingProgressCard extends ConsumerWidget {
  final MovingSession session;
  final List<MovingItem> items;

  const _MovingProgressCard({
    required this.session,
    required this.items,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packed = items.where((i) => i.isPacked).length;
    final total = items.length;

    return _cardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Moving in Progress 📦',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            session.name,
            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          if (total == 0)
            const Text(
              'No items added yet',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            )
          else ...[
            Center(
              child: Text(
                '${(packed / total * 100).round()}% packed',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: LinearProgressIndicator(
                value: packed / total,
                backgroundColor: Colors.grey[200],
                valueColor: const AlwaysStoppedAnimation(AppTheme.primary),
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.chipBg,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    '$packed packed',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    '${total - packed} remaining',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    textStyle: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  onPressed: () => context.go('/utilities/moving'),
                  child: const Text('View Packing List'),
                ),
              ),
              const SizedBox(width: 12),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () => _confirmEndSession(context, ref),
                child: const Text('End Session'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmEndSession(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End Moving Session?'),
        content: const Text(
            'This will end the current moving session and remove all packed items.'),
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
}

// ── AppBar Title (brand + floor subtitle) ─────────────────────────────────

class _AppBarTitle extends ConsumerWidget {
  const _AppBarTitle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = ref.watch(altitudeStatusProvider.select((s) => s.kind));
    final floor = ref.watch(altitudeStatusProvider.select((s) => s.floor));

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Icon(Icons.home, color: Colors.white, size: 16),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'HomeStock',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            _FloorSubtitle(kind: kind, floor: floor),
          ],
        ),
      ],
    );
  }
}

/// Only this tiny widget re-renders when floor/kind changes.
class _FloorSubtitle extends StatelessWidget {
  final AltitudeStatusKind kind;
  final Floor? floor;

  const _FloorSubtitle({required this.kind, required this.floor});

  @override
  Widget build(BuildContext context) {
    switch (kind) {
      case AltitudeStatusKind.disabled:
        return const SizedBox.shrink();

      case AltitudeStatusKind.noBarometer:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sensors_off, size: 10, color: Colors.grey[400]),
            const SizedBox(width: 3),
            Text(
              'No floor sensor',
              style: TextStyle(fontSize: 10, color: Colors.grey[400]),
            ),
          ],
        );

      case AltitudeStatusKind.notCalibrated:
        return GestureDetector(
          onTap: () => Navigator.of(context, rootNavigator: true)
              .pushNamed('/settings'),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.tune, size: 10, color: AppTheme.primary),
              SizedBox(width: 3),
              Text(
                'Set up floor detection',
                style: TextStyle(
                    fontSize: 10,
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        );

      case AltitudeStatusKind.checking:
      case AltitudeStatusKind.reading:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 8,
              height: 8,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: AppTheme.primary.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'Detecting floor…',
              style: TextStyle(fontSize: 10, color: Colors.grey[500]),
            ),
          ],
        );

      case AltitudeStatusKind.floorDetected:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_on, size: 10, color: AppTheme.primary),
            const SizedBox(width: 2),
            Text(
              floor?.name ?? '',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppTheme.primary,
              ),
            ),
          ],
        );

      case AltitudeStatusKind.betweenFloors:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.vertical_align_center, size: 10, color: Colors.orange[700]),
            const SizedBox(width: 3),
            Text(
              'Between floors',
              style: TextStyle(fontSize: 10, color: Colors.orange[700]),
            ),
          ],
        );
    }
  }
}

// ── Tasks Home Card ────────────────────────────────────────────────────────

class _TasksHomeCard extends ConsumerWidget {
  const _TasksHomeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(homeTaskProvider).valueOrNull ?? [];
    final active = tasks.where((t) => t.isActive).toList();
    final overdue = tasks.where((t) => t.isOverdue).toList();
    final preview = active.take(3).toList();

    return GestureDetector(
      onTap: () => context.push('/utilities/tasks'),
      child: _cardShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _cardHeader('Home Tasks', AppTheme.primary),
                const Spacer(),
                if (overdue.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      '${overdue.length} overdue',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.red),
                    ),
                  )
                else if (active.isNotEmpty)
                  Text(
                    '${active.length} pending',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right,
                    size: 16, color: AppTheme.textSecondary),
              ],
            ),
            if (preview.isNotEmpty) ...[
              const SizedBox(height: 10),
              ...preview.map((t) => _TaskPreviewRow(task: t)),
            ] else ...[
              const SizedBox(height: 12),
              const Text('All tasks done!',
                  style: TextStyle(
                      fontSize: 13, color: AppTheme.textSecondary)),
            ],
          ],
        ),
      ),
    );
  }
}

class _TaskPreviewRow extends StatelessWidget {
  final HomeTask task;
  const _TaskPreviewRow({required this.task});

  @override
  Widget build(BuildContext context) {
    final (statusColor, _) = switch (task.status) {
      HomeTaskStatus.todo => (AppTheme.textSecondary, ''),
      HomeTaskStatus.inProgress => (const Color(0xFF0091EA), ''),
      HomeTaskStatus.done => (AppTheme.primary, ''),
      HomeTaskStatus.cancelled => (Colors.red, ''),
    };

    final priorityColor = switch (task.priority) {
      HomeTaskPriority.low => Colors.grey[300]!,
      HomeTaskPriority.normal => AppTheme.primary.withValues(alpha: 0.5),
      HomeTaskPriority.high => Colors.orange,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          // Priority dot
          Container(
            width: 3,
            height: 32,
            decoration: BoxDecoration(
              color: priorityColor,
              borderRadius: BorderRadius.circular(100),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              task.title,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          // Status badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              task.status == HomeTaskStatus.todo
                  ? 'To Do'
                  : task.status == HomeTaskStatus.inProgress
                      ? 'In Progress'
                      : task.status == HomeTaskStatus.done
                          ? 'Done'
                          : 'Cancelled',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: statusColor),
            ),
          ),
          if (task.isOverdue) ...[
            const SizedBox(width: 6),
            const Icon(Icons.warning_amber_rounded,
                size: 14, color: Colors.red),
          ],
        ],
      ),
    );
  }
}

// ── Profile Switcher ──────────────────────────────────────────────────────

class _ProfileSwitcher extends ConsumerWidget {
  const _ProfileSwitcher();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeUser = ref.watch(activeUserProvider);
    if (activeUser == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => _showUserSwitcher(context, ref),
      child: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AvatarChip(
              name: activeUser.name,
              colorHex: activeUser.avatarColor,
              small: true,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                activeUser.name.length > 10
                    ? '${activeUser.name.substring(0, 9)}…'
                    : activeUser.name,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.keyboard_arrow_down,
                size: 16, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }

  Future<void> _showUserSwitcher(
      BuildContext context, WidgetRef ref) async {
    final users = ref.read(usersProvider).valueOrNull ?? [];
    final activeUser = ref.read(activeUserProvider);

    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'Switch Profile',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            ...users.map((user) {
              final isActive = user.id == activeUser?.id;
              return ListTile(
                leading: AvatarChip(
                  name: user.name,
                  colorHex: user.avatarColor,
                  selected: isActive,
                ),
                title: Text(
                  user.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isActive
                        ? AppTheme.primary
                        : AppTheme.textPrimary,
                  ),
                ),
                subtitle: Text(user.role.name[0].toUpperCase() +
                    user.role.name.substring(1)),
                trailing: isActive
                    ? const Icon(Icons.check_circle,
                        color: AppTheme.primary)
                    : null,
                onTap: () async {
                  sheetContext.pop();
                  await ref
                      .read(usersProvider.notifier)
                      .setActiveUser(user.id);
                },
              );
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ── Safety Home Card ──────────────────────────────────────────────────────────

class _SafetyHomeCard extends ConsumerWidget {
  const _SafetyHomeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final safetyAsync = ref.watch(safetyProvider);
    final items = safetyAsync.valueOrNull ?? [];
    final attentionItems = items
        .where((i) =>
            i.status.name == 'needsAttention' ||
            i.status.name == 'expired' ||
            i.status.name == 'missing')
        .toList();
    final overdueItems = items.where((i) {
      if (i.nextCheckDueAt == null) return false;
      return i.nextCheckDueAt!.isBefore(DateTime.now());
    }).toList();
    final totalNeedingAttention = {
      ...attentionItems,
      ...overdueItems,
    }.length;

    DateTime? lastFullCheckDate;
    if (items.isNotEmpty && totalNeedingAttention == 0) {
      final checked = items
          .where((i) => i.lastCheckedAt != null)
          .map((i) => i.lastCheckedAt!)
          .toList();
      if (checked.isNotEmpty) {
        checked.sort((a, b) => b.compareTo(a));
        lastFullCheckDate = checked.first;
      }
    }

    return GestureDetector(
      onTap: () => context.push('/utilities/safety'),
      child: _cardShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _cardHeader('Home Safety', Colors.orange),
                const Spacer(),
                const Icon(Icons.chevron_right,
                    size: 16, color: AppTheme.textSecondary),
              ],
            ),
            const SizedBox(height: 12),
            if (totalNeedingAttention == 0) ...[
              Row(
                children: [
                  const Icon(Icons.check_circle,
                      color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'All Clear ✅',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.green),
                  ),
                  if (lastFullCheckDate != null) ...[
                    const Spacer(),
                    Text(
                      _relativeDate(lastFullCheckDate),
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary),
                    ),
                  ],
                ],
              ),
            ] else ...[
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      '$totalNeedingAttention item${totalNeedingAttention == 1 ? '' : 's'} need attention',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.red),
                    ),
                  ),
                ],
              ),
              if (attentionItems.isNotEmpty || overdueItems.isNotEmpty) ...[
                const SizedBox(height: 8),
                Builder(builder: (_) {
                  final preview = [
                    ...overdueItems,
                    ...attentionItems
                        .where((i) => !overdueItems.contains(i)),
                  ].take(2).toList();
                  return Column(
                    children: preview
                        .map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  Icon(Icons.warning_amber_rounded,
                                      size: 14,
                                      color: item.status.name == 'expired'
                                          ? Colors.red
                                          : Colors.orange),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      item.name,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.textSecondary),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ))
                        .toList(),
                  );
                }),
              ],
            ],
          ],
        ),
      ),
    );
  }

  String _relativeDate(DateTime date) {
    final diff = DateTime.now().difference(date).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return '$diff days ago';
  }
}

// ── Chore Leaderboard Home Card ────────────────────────────────────────────────

class _ChoreLeaderboardHomeCard extends ConsumerWidget {
  const _ChoreLeaderboardHomeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scoresAsync = ref.watch(choreScoresProvider);
    final users = ref.watch(usersProvider).valueOrNull ?? [];
    final activeUser = ref.watch(activeUserProvider);
    final scores = scoresAsync.valueOrNull ?? [];

    if (scores.isEmpty) return const SizedBox.shrink();

    scores.sort((a, b) => b.totalPoints.compareTo(a.totalPoints));
    final top = scores.first;
    final topUser = users.where((u) => u.id == top.userId).firstOrNull;
    final myScore = activeUser != null
        ? scores.where((s) => s.userId == activeUser.id).firstOrNull
        : null;
    final myRank = myScore != null ? scores.indexOf(myScore) + 1 : null;

    return GestureDetector(
      onTap: () => context.push('/utilities/chores/leaderboard'),
      child: _cardShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _cardHeader('Chore Leaderboard', Colors.amber),
                const Spacer(),
                const Icon(Icons.chevron_right,
                    size: 16, color: AppTheme.textSecondary),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                // #1 entry
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFD700),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text('1',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    topUser?.name ?? 'Unknown',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${top.totalPoints} pts',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary),
                ),
                if (top.currentStreak > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.orange[50],
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      '🔥 ${top.currentStreak}d',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.deepOrange),
                    ),
                  ),
                ],
              ],
            ),
            if (myScore != null &&
                myScore.userId != top.userId) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '#$myRank',
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primary),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'You',
                    style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary),
                  ),
                  const Spacer(),
                  Text(
                    '${myScore.totalPoints} pts',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Emergency Info Setup Card ─────────────────────────────────────────────────

class _EmergencyInfoSetupCard extends ConsumerWidget {
  const _EmergencyInfoSetupCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => context.push('/emergency/edit-household'),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.red[50],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.red.withValues(alpha: 0.25)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.sos, color: Colors.red, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Set Up Emergency Info',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Add your home address and emergency contacts so your household is prepared.',
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: const Text(
                      'Set Up Now',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                size: 18, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}

// ── Sync Conflict Banner ──────────────────────────────────────────────────────

class _SyncConflictBanner extends StatelessWidget {
  final int count;
  const _SyncConflictBanner({required this.count});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/sync/conflicts'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.amber.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.amber.shade300),
          boxShadow: [
            BoxShadow(
                color: Colors.amber.withValues(alpha: 0.12),
                blurRadius: 6,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: Colors.amber, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '⚠️ $count sync conflict${count == 1 ? '' : 's'} need your attention',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary),
                  ),
                  const Text(
                    'Tap to resolve',
                    style: TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Resolve Now',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
