import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/floor.dart';
import '../../providers/floor_provider.dart';
import '../../providers/altitude_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/item_fields_provider.dart';
import '../../providers/notification_settings_provider.dart';
import '../../providers/moving_provider.dart';
import '../../providers/activity_log_provider.dart';
import '../../providers/home_settings_provider.dart';
import '../../providers/lan_sync_provider.dart';
import '../../services/home_screen_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final floorsAsync = ref.watch(floorsProvider);
    final floors = floorsAsync.valueOrNull ?? [];
    final altitudeEnabled = ref.watch(altitudeEnabledProvider);
    final users = ref.watch(usersProvider).valueOrNull ?? [];
    final activeSession = ref.watch(movingSessionProvider).valueOrNull;
    final notifSettings = ref.watch(notificationSettingsProvider);

    return _build(context, ref, floors, altitudeEnabled, users, activeSession, notifSettings);
  }

  Future<void> _confirmClearLog(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Activity Log?'),
        content: const Text('This will permanently delete all activity logs.'),
        actions: [
          TextButton(
            onPressed: () => dialogContext.pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => dialogContext.pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(activityLogsProvider.notifier).clearAll();
    }
  }

  Widget _build(
    BuildContext context,
    WidgetRef ref,
    List floors,
    bool altitudeEnabled,
    List users,
    dynamic activeSession,
    Map<String, dynamic> notifSettings,
  ) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Settings'),
        leading: const BackButton(),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          // ── Dashboard ─────────────────────────────────────────
          _SectionHeader('Overview'),
          _Card(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.chipBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.dashboard_outlined,
                    color: AppTheme.primary, size: 20),
              ),
              title: const Text(
                'Dashboard',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Home health & insights',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/dashboard'),
            ),
          ),

          // ── Household ────────────────────────────────────────
          _SectionHeader('Household'),
          _Card(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.chipBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.people_outline,
                    color: AppTheme.primary, size: 20),
              ),
              title: const Text(
                'Manage Members',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${users.length} member${users.length == 1 ? '' : 's'}',
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/household'),
            ),
          ),

          // ── Home Screen ──────────────────────────────────────
          _SectionHeader('Home Screen'),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'QUICK ACTIONS',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        letterSpacing: 0.8,
                        color: AppTheme.textSecondary),
                  ),
                ),
                Consumer(builder: (context, ref, _) {
                  final actions = ref.watch(quickActionsProvider);
                  return ReorderableListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    onReorder: (oldIndex, newIndex) =>
                        ref.read(quickActionsProvider.notifier).reorder(oldIndex, newIndex),
                    children: actions.asMap().entries.map((e) {
                      final idx = e.key;
                      final action = e.value;
                      return ListTile(
                        key: ValueKey(action.type),
                        contentPadding: EdgeInsets.zero,
                        leading: ReorderableDragStartListener(
                          index: idx,
                          child: const Icon(Icons.drag_handle,
                              color: AppTheme.textSecondary),
                        ),
                        title: Text(
                          _qaLabel(action.type),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        trailing: Switch(
                          value: action.enabled,
                          onChanged: (_) => ref
                              .read(quickActionsProvider.notifier)
                              .toggle(action.type),
                          activeThumbColor: AppTheme.primary,
                        ),
                      );
                    }).toList(),
                  );
                }),
                const Divider(),
                const Padding(
                  padding: EdgeInsets.only(top: 4, bottom: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'CARD VISIBILITY',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          letterSpacing: 0.8,
                          color: AppTheme.textSecondary),
                    ),
                  ),
                ),
                Consumer(builder: (context, ref, _) {
                  final cv = ref.watch(cardVisibilityProvider);
                  return Column(children: [
                    _VisibilityRow(
                        'Expiring Soon',
                        cv.showExpiry,
                        () => ref
                            .read(cardVisibilityProvider.notifier)
                            .toggle('expiry')),
                    _VisibilityRow(
                        'Warranties Expiring',
                        cv.showWarranty,
                        () => ref
                            .read(cardVisibilityProvider.notifier)
                            .toggle('warranty')),
                    _VisibilityRow(
                        'Overdue Lendings',
                        cv.showLending,
                        () => ref
                            .read(cardVisibilityProvider.notifier)
                            .toggle('lending')),
                    _VisibilityRow(
                        'Stock Alerts',
                        cv.showStock,
                        () => ref
                            .read(cardVisibilityProvider.notifier)
                            .toggle('stock')),
                    _VisibilityRow(
                        'Home Insights',
                        cv.showInsights,
                        () => ref
                            .read(cardVisibilityProvider.notifier)
                            .toggle('insights')),
                    _VisibilityRow(
                        'Home Health',
                        cv.showHealth,
                        () => ref
                            .read(cardVisibilityProvider.notifier)
                            .toggle('health')),
                    _VisibilityRow(
                        'Recently Added',
                        cv.showRecent,
                        () => ref
                            .read(cardVisibilityProvider.notifier)
                            .toggle('recent')),
                  ]);
                }),
              ],
            ),
          ),

          // ── Location Tracking ────────────────────────────────
          _SectionHeader('Location Tracking'),
          _Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: altitudeEnabled
                              ? AppTheme.chipBg
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.sensors,
                          size: 20,
                          color: altitudeEnabled
                              ? AppTheme.primary
                              : AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Floor Detection',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Uses barometer to detect which floor you\'re on. '
                              'Not all devices have a barometer.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Switch(
                        value: altitudeEnabled,
                        onChanged: (v) =>
                            ref.read(altitudeEnabledProvider.notifier).setEnabled(v),
                        activeThumbColor: AppTheme.primary,
                      ),
                    ],
                  ),
                ),
                if (!altitudeEnabled) ...[
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Floor detection is off. The "You are here" indicator '
                      'and floor highlights will be hidden.',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ── House Setup ─────────────────────────────────────
          _SectionHeader('House Setup'),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Number of floors counter
                const _RowLabel(
                  label: 'Number of Floors',
                  subtitle: 'Minimum 1 required',
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _CounterButton(
                      icon: Icons.remove,
                      onTap: floors.length <= 1
                          ? null
                          : () => ref
                              .read(floorsProvider.notifier)
                              .setFloorCount(floors.length - 1),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${floors.length}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    _CounterButton(
                      icon: Icons.add,
                      onTap: () => ref
                          .read(floorsProvider.notifier)
                          .setFloorCount(floors.length + 1),
                    ),
                  ],
                ),

                // Only show altitude calibration rows when tracking is on
                if (altitudeEnabled) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),

                  // Floor list with altitude calibration
                  const Text(
                    'Floors & Altitude Ranges',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Calibrate each floor so HomeStock knows which floor you\'re on.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (floors.isEmpty)
                    const Text(
                      'No floors yet.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    )
                  else
                    // Highest floor first (building order)
                    ...List<Floor>.from(floors)
                        .reversed
                        .map((floor) => _FloorAltitudeRow(floor: floor)),
                ],
              ],
            ),
          ),

          // ── Location Hierarchy ──────────────────────────────
          _SectionHeader('Location Hierarchy'),
          _Card(
            child: Column(
              children: [
                _HierarchyRow(name: 'Floor', order: 1, isActive: true, isLocked: true),
                const Divider(height: 1),
                _HierarchyRow(name: 'Room', order: 2, isActive: true, isLocked: true),
                const Divider(height: 1),
                _HierarchyRow(name: 'Furniture / Zone', order: 3, isActive: false, comingSoon: true),
                const Divider(height: 1),
                _HierarchyRow(name: 'Shelf / Drawer', order: 4, isActive: false, comingSoon: true),
              ],
            ),
          ),

          // ── Item Fields ─────────────────────────────────────
          _SectionHeader('Item Fields'),
          _Card(
            child: Column(
              children: ItemField.values.asMap().entries.map((e) {
                final field = e.value;
                final isLast = e.key == ItemField.values.length - 1;
                final enabled = ref.watch(itemFieldsProvider).contains(field);
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              field.label,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: AppTheme.textPrimary),
                            ),
                          ),
                          Switch(
                            value: enabled,
                            onChanged: (_) => ref
                                .read(itemFieldsProvider.notifier)
                                .toggle(field),
                            activeThumbColor: AppTheme.primary,
                          ),
                        ],
                      ),
                    ),
                    if (!isLast) const Divider(height: 1),
                  ],
                );
              }).toList(),
            ),
          ),

          // ── Moving Mode ─────────────────────────────────────
          _SectionHeader('Moving Mode'),
          _Card(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    activeSession != null
                        ? 'Active Session: ${activeSession.name}'
                        : 'No active session',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: Text(
                    activeSession != null
                        ? 'Tap to manage'
                        : 'Start a moving session to track packing',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/utilities/moving'),
                ),
              ],
            ),
          ),

          // ── Activity Log ─────────────────────────────────────
          _SectionHeader('Activity Log'),
          _Card(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child:
                    Icon(Icons.delete_outline, color: Colors.red[400], size: 20),
              ),
              title: const Text('Clear Activity Log',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Remove all logged activity',
                  style:
                      TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              onTap: () => _confirmClearLog(context, ref),
            ),
          ),

          // ── Notifications ────────────────────────────────────
          _SectionHeader('Notifications'),
          _Card(
            child: Column(
              children: [
                // Expiry reminder
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Expiry reminder',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppTheme.textPrimary)),
                            Text('Notify before item expires',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary)),
                          ],
                        ),
                      ),
                      Switch(
                        value: notifSettings['notifyExpiry'] as bool,
                        onChanged: (v) => ref
                            .read(notificationSettingsProvider.notifier)
                            .setNotifyExpiry(v),
                        activeThumbColor: AppTheme.primary,
                      ),
                    ],
                  ),
                ),
                if (notifSettings['notifyExpiry'] as bool) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Text('Remind',
                            style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary)),
                        const SizedBox(width: 10),
                        DropdownButton<int>(
                          value: notifSettings['expiryDays'] as int,
                          items: [1, 3, 7, 14, 30]
                              .map((d) => DropdownMenuItem(
                                    value: d,
                                    child: Text('$d days before'),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              ref
                                  .read(notificationSettingsProvider.notifier)
                                  .setExpiryDays(v);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                const Divider(height: 1),
                // Warranty reminder
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Warranty reminder',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppTheme.textPrimary)),
                            Text('Notify 30 days before warranty expires',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary)),
                          ],
                        ),
                      ),
                      Switch(
                        value: notifSettings['notifyWarranty'] as bool,
                        onChanged: (v) => ref
                            .read(notificationSettingsProvider.notifier)
                            .setNotifyWarranty(v),
                        activeThumbColor: AppTheme.primary,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                // Lending due reminder
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Lending due reminder',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppTheme.textPrimary)),
                            Text('Notify on the due date of lent items',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary)),
                          ],
                        ),
                      ),
                      Switch(
                        value: notifSettings['notifyLending'] as bool,
                        onChanged: (v) => ref
                            .read(notificationSettingsProvider.notifier)
                            .setNotifyLending(v),
                        activeThumbColor: AppTheme.primary,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, indent: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text('Stock alerts',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14)),
                            SizedBox(height: 2),
                            Text(
                                'Notify when an item goes out of stock',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary)),
                          ],
                        ),
                      ),
                      Switch(
                        value: notifSettings['notifyStockAlerts'] as bool? ??
                            true,
                        onChanged: (v) => ref
                            .read(notificationSettingsProvider.notifier)
                            .setNotifyStockAlerts(v),
                        activeThumbColor: AppTheme.primary,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, indent: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text('Chore reminders',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14)),
                            SizedBox(height: 2),
                            Text(
                                'Notify when a chore is due',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary)),
                          ],
                        ),
                      ),
                      Switch(
                        value: notifSettings['notifyChores'] as bool? ?? true,
                        onChanged: (v) => ref
                            .read(notificationSettingsProvider.notifier)
                            .setNotifyChores(v),
                        activeThumbColor: AppTheme.primary,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, indent: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text('Safety check reminders',
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14)),
                            SizedBox(height: 2),
                            Text(
                                'Notify when a safety item is due for inspection',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary)),
                          ],
                        ),
                      ),
                      Switch(
                        value: notifSettings['notifySafety'] as bool? ?? true,
                        onChanged: (v) => ref
                            .read(notificationSettingsProvider.notifier)
                            .setNotifySafety(v),
                        activeThumbColor: AppTheme.primary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── About ───────────────────────────────────────────
          // ── LAN Sync ─────────────────────────────────────────
          _SectionHeader('LAN Sync'),
          _SyncSection(),

          _SectionHeader('About'),
          _Card(
            child: Column(
              children: [
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.chipBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.home, color: AppTheme.primary, size: 20),
                  ),
                  title: const Text(
                    AppConstants.appName,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Version ${AppConstants.version}',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ── LAN Sync section ──────────────────────────────────────────────────────────

class _SyncSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(syncSettingsProvider);
    final conflictCount = ref.watch(conflictCountProvider);
    final repo = ref.watch(syncRepoProvider);
    final lastSync = repo.lastSyncAt;

    final intervals = [1, 2, 5, 10, 30];

    return _Card(
      child: Column(
        children: [
          // Enable sync toggle
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enable LAN Sync',
                style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text(
              'Auto-sync with devices on the same Wi-Fi',
              style:
                  TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            value: settings.enabled,
            onChanged: (v) =>
                ref.read(syncSettingsProvider.notifier).setEnabled(v),
          ),

          if (settings.enabled) ...[
            const Divider(height: 1),

            // Sync interval
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sync Interval',
                            style:
                                TextStyle(fontWeight: FontWeight.w700)),
                        Text('How often to sync in foreground',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary)),
                      ],
                    ),
                  ),
                  DropdownButton<int>(
                    value: intervals.contains(settings.intervalMinutes)
                        ? settings.intervalMinutes
                        : 5,
                    underline: const SizedBox.shrink(),
                    items: intervals
                        .map((m) => DropdownMenuItem(
                              value: m,
                              child: Text('${m}m'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        ref
                            .read(syncSettingsProvider.notifier)
                            .setInterval(v);
                      }
                    },
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // Sync Now
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sync Now',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                lastSync != null
                    ? 'Last synced ${_relTime(lastSync)}'
                    : 'Never synced',
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary),
              ),
              trailing: const Icon(Icons.sync, color: AppTheme.primary),
              onTap: () =>
                  ref.read(syncEngineProvider).sync(),
            ),

            const Divider(height: 1),

            // Resolve conflicts
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Resolve Conflicts',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                conflictCount == 0
                    ? 'No pending conflicts'
                    : '$conflictCount pending',
                style: TextStyle(
                    fontSize: 12,
                    color: conflictCount > 0
                        ? Colors.amber
                        : AppTheme.textSecondary),
              ),
              trailing: conflictCount > 0
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.amber,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text('$conflictCount',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                    )
                  : const Icon(Icons.chevron_right),
              onTap: () => context.push('/sync/conflicts'),
            ),

            const Divider(height: 1),

            // Join household
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Join Existing Household',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text(
                'Import data from another HomeStock device',
                style:
                    TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/sync/join'),
            ),

            const Divider(height: 1),

            // Discovery diagnostics
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Discovery Diagnostics',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text(
                'Real-time mDNS log + manual peer entry',
                style: TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary),
              ),
              leading: const Icon(Icons.bug_report_outlined,
                  color: AppTheme.textSecondary),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/sync/diagnostics'),
            ),

            const Divider(height: 1),

            // Known devices
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Known Devices',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                '${repo.knownDevices.length} device(s) remembered',
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showKnownDevices(context, ref),
            ),

            const Divider(height: 1),

            // Reset sync data
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Reset Sync Data',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: Colors.red)),
              subtitle: const Text(
                'Clears all sync history and known devices',
                style:
                    TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              trailing: const Icon(Icons.delete_outline, color: Colors.red),
              onTap: () => _confirmResetSync(context, ref),
            ),
          ],
        ],
      ),
    );
  }

  String _relTime(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  void _showKnownDevices(BuildContext context, WidgetRef ref) {
    final repo = ref.read(syncRepoProvider);
    final devices = repo.knownDevices;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: DraggableScrollableSheet(
          initialChildSize: 0.5,
          expand: false,
          builder: (_, ctrl) => Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Known Devices',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              Expanded(
                child: ListView.separated(
                  controller: ctrl,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: devices.length,
                  separatorBuilder: (ctx, i) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final d = devices[i];
                    return Dismissible(
                      key: ValueKey(d.deviceId),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 16),
                        child: const Icon(Icons.delete,
                            color: Colors.white),
                      ),
                      onDismissed: (_) => repo.forgetDevice(d.deviceId),
                      child: ListTile(
                        leading: Icon(
                          d.platform == 'android'
                              ? Icons.android
                              : Icons.apple,
                          color: AppTheme.textSecondary,
                        ),
                        title: Text(d.deviceName),
                        subtitle: Text(d.ipAddress,
                            style: const TextStyle(fontSize: 11)),
                        trailing: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: d.isOnline
                                ? Colors.green
                                : d.isRecent
                                    ? Colors.amber
                                    : Colors.grey,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmResetSync(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset Sync Data?'),
        content: const Text(
            'This will clear all known devices, sync history, and pending conflicts. '
            'Your local data is not affected.'),
        actions: [
          TextButton(
              onPressed: () => dialogContext.pop(false),
              child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => dialogContext.pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(syncRepoProvider).resetSyncData();
      ref.read(pendingConflictsProvider.notifier).refresh();
    }
  }
}

// ── Floor altitude row ─────────────────────────────────────────────────────

class _FloorAltitudeRow extends ConsumerWidget {
  final Floor floor;
  const _FloorAltitudeRow({required this.floor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final altAsync = ref.watch(smoothedAltitudeProvider);
    final currentAlt = altAsync.valueOrNull;
    final isCurrentFloor = currentAlt != null && floor.containsAltitude(currentAlt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isCurrentFloor
            ? AppTheme.primary.withValues(alpha: 0.06)
            : AppTheme.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isCurrentFloor ? AppTheme.primary.withValues(alpha: 0.3) : AppTheme.divider,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          leading: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isCurrentFloor ? AppTheme.primary : AppTheme.chipBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.domain,
              color: isCurrentFloor ? Colors.white : AppTheme.primary,
              size: 16,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  floor.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              if (isCurrentFloor)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: const Text(
                    'You are here',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          subtitle: Text(
            floor.isAltitudeCalibrated
                ? '${floor.altitudeMin!.toStringAsFixed(1)} m – ${floor.altitudeMax!.toStringAsFixed(1)} m'
                : 'Not calibrated',
            style: TextStyle(
              fontSize: 12,
              color: floor.isAltitudeCalibrated
                  ? AppTheme.textSecondary
                  : Colors.orange[700],
            ),
          ),
          children: [
            _AltitudeCalibrationPanel(
              floor: floor,
              currentAltitude: currentAlt,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Altitude calibration panel ─────────────────────────────────────────────

class _AltitudeCalibrationPanel extends ConsumerWidget {
  final Floor floor;
  final double? currentAltitude;

  const _AltitudeCalibrationPanel({
    required this.floor,
    required this.currentAltitude,
  });

  static const _toleranceMeters = 1.5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Live altitude readout
        if (currentAltitude != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.chipBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.sensors, color: AppTheme.primary, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Current altitude: ${currentAltitude!.toStringAsFixed(2)} m',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.sensors_off, color: Colors.grey[400], size: 16),
                const SizedBox(width: 6),
                Text(
                  'No barometer reading yet',
                  style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                ),
              ],
            ),
          ),

        const SizedBox(height: 10),

        // Calibrate at current altitude button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.my_location, size: 16),
            label: Text(floor.isAltitudeCalibrated
                ? 'Re-calibrate at current altitude'
                : 'Calibrate at current altitude'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 42),
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            onPressed: currentAltitude == null
                ? null
                : () => _calibrateAtCurrent(context, ref, currentAltitude!),
          ),
        ),

        const SizedBox(height: 6),

        // Manual edit button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Set range manually'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 42),
              foregroundColor: AppTheme.primary,
              side: const BorderSide(color: AppTheme.primary),
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            onPressed: () => _showManualDialog(context, ref),
          ),
        ),

        if (floor.isAltitudeCalibrated) ...[
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              icon: Icon(Icons.clear, size: 16, color: Colors.red[400]),
              label: Text('Clear calibration',
                  style: TextStyle(color: Colors.red[400], fontSize: 13)),
              onPressed: () => _clearCalibration(ref),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _calibrateAtCurrent(
    BuildContext context, WidgetRef ref, double alt) async {
    floor
      ..altitudeMin = alt - _toleranceMeters
      ..altitudeMax = alt + _toleranceMeters;
    await ref.read(floorsProvider.notifier).saveFloor(floor);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${floor.name} calibrated: '
            '${floor.altitudeMin!.toStringAsFixed(1)} – '
            '${floor.altitudeMax!.toStringAsFixed(1)} m',
          ),
        ),
      );
    }
  }

  Future<void> _showManualDialog(BuildContext context, WidgetRef ref) async {
    final minCtrl = TextEditingController(
        text: floor.altitudeMin?.toStringAsFixed(1) ?? '');
    final maxCtrl = TextEditingController(
        text: floor.altitudeMax?.toStringAsFixed(1) ?? '');

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${floor.name} — Altitude Range'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (currentAltitude != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Current reading: ${currentAltitude!.toStringAsFixed(2)} m',
                  style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13),
                ),
              ),
            TextField(
              controller: minCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Min altitude (m)',
                hintText: 'e.g. 0.0',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: maxCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Max altitude (m)',
                hintText: 'e.g. 3.0',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => dialogContext.pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final minVal = double.tryParse(minCtrl.text.trim());
              final maxVal = double.tryParse(maxCtrl.text.trim());
              if (minVal != null && maxVal != null && minVal < maxVal) {
                floor
                  ..altitudeMin = minVal
                  ..altitudeMax = maxVal;
                await ref.read(floorsProvider.notifier).saveFloor(floor);
                if (dialogContext.mounted) dialogContext.pop();
              }
            },
            child: const Text('Save',
                style: TextStyle(color: AppTheme.primary)),
          ),
        ],
      ),
    );
    minCtrl.dispose();
    maxCtrl.dispose();
  }

  Future<void> _clearCalibration(WidgetRef ref) async {
    floor
      ..altitudeMin = null
      ..altitudeMax = null;
    await ref.read(floorsProvider.notifier).saveFloor(floor);
  }
}

// ── Shared sub-widgets ─────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppTheme.textSecondary,
            letterSpacing: 0.8,
          ),
        ),
      );
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      );
}

class _RowLabel extends StatelessWidget {
  final String label;
  final String? subtitle;
  const _RowLabel({required this.label, this.subtitle});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppTheme.textPrimary)),
          if (subtitle != null)
            Text(subtitle!,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary)),
        ],
      );
}

class _CounterButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _CounterButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: enabled ? AppTheme.primary : Colors.grey[200],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon,
            color: enabled ? Colors.white : Colors.grey[400], size: 20),
      ),
    );
  }
}

class _HierarchyRow extends StatelessWidget {
  final String name;
  final int order;
  final bool isActive;
  final bool isLocked;
  final bool comingSoon;

  const _HierarchyRow({
    required this.name,
    required this.order,
    required this.isActive,
    this.isLocked = false,
    this.comingSoon = false,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isActive ? AppTheme.chipBg : Colors.grey[100],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text('$order',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isActive
                            ? AppTheme.primary
                            : AppTheme.textSecondary)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(name,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: isActive
                          ? AppTheme.textPrimary
                          : AppTheme.textSecondary)),
            ),
            if (comingSoon)
              _ComingSoonBadge()
            else if (isLocked)
              const Icon(Icons.lock_outline,
                  size: 16, color: AppTheme.textSecondary)
            else
              Switch(
                  value: isActive,
                  onChanged: null,
                  activeThumbColor: AppTheme.primary),
          ],
        ),
      );
}

class _ComingSoonBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.amber[50],
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: Colors.amber[300]!),
        ),
        child: Text(
          'Coming Soon',
          style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.amber[700]),
        ),
      );
}

// ── Home Screen settings helpers ───────────────────────────────────────────

String _qaLabel(QuickActionType type) {
  switch (type) {
    case QuickActionType.addItem:
      return 'Add Item';
    case QuickActionType.shoppingList:
      return 'Shopping List';
    case QuickActionType.lendItem:
      return 'Lend Item';
    case QuickActionType.startPacking:
      return 'Start Packing';
    case QuickActionType.useItem:
      return 'Use Item';
  }
}

class _VisibilityRow extends StatelessWidget {
  final String label;
  final bool value;
  final VoidCallback onTap;
  const _VisibilityRow(this.label, this.value, this.onTap);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary),
              ),
            ),
            Switch(
              value: value,
              onChanged: (_) => onTap(),
              activeThumbColor: AppTheme.primary,
            ),
          ],
        ),
      );
}
