import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/sync/device_info.dart';
import '../../providers/lan_sync_provider.dart';
import '../../services/sync_engine.dart';

/// Shows sync status, active peers, and quick actions.
/// Open via: showModalBottomSheet(builder: (_) => const SyncStatusSheet())
class SyncStatusSheet extends ConsumerWidget {
  const SyncStatusSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(syncStatusProvider);
    final peersAsync = ref.watch(activePeersProvider);
    final repo = ref.watch(syncRepoProvider);
    final lastSync = repo.lastSyncAt;

    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.85,
      expand: false,
      builder: (_, ctrl) => Column(
        children: [
          // Handle
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Row(
              children: [
                const Text('Sync Status',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary)),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    context.pop();
                    context.push('/settings/sync');
                  },
                  child: const Text('Manage'),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              controller: ctrl,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                // Last sync time
                _InfoTile(
                  icon: Icons.history,
                  label: 'Last synced',
                  value: lastSync != null
                      ? _relativeTime(lastSync)
                      : 'Never',
                ),

                // Current status
                statusAsync.when(
                  data: (s) => _InfoTile(
                    icon: _statusIcon(s),
                    label: 'Status',
                    value: _statusLabel(s),
                    iconColor: _statusColor(s),
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (err, st) => const SizedBox.shrink(),
                ),

                const SizedBox(height: 16),

                // Sync Now button
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () =>
                        ref.read(syncEngineProvider).sync(),
                    icon: const Icon(Icons.sync),
                    label: const Text('Sync Now'),
                    style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primary),
                  ),
                ),

                const SizedBox(height: 24),

                // Peers section
                const Text('DEVICES ON NETWORK',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: AppTheme.textSecondary)),
                const SizedBox(height: 10),

                peersAsync.when(
                  data: (peers) => peers.isEmpty
                      ? const _NoPeers()
                      : Column(
                          children: peers
                              .map((p) => _PeerTile(peer: p))
                              .toList(),
                        ),
                  loading: () => const Center(
                      child: CircularProgressIndicator()),
                  error: (e, _) => Text('Error: $e'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _relativeTime(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d').format(t);
  }

  IconData _statusIcon(SyncStatus s) => switch (s) {
        SyncStatus.synced => Icons.wifi,
        SyncStatus.syncing => Icons.sync,
        SyncStatus.conflict => Icons.warning_amber_rounded,
        SyncStatus.noPeers => Icons.wifi_find,
        SyncStatus.noWifi => Icons.wifi_off,
        SyncStatus.error => Icons.error_outline,
        SyncStatus.idle => Icons.wifi_off,
      };

  String _statusLabel(SyncStatus s) => switch (s) {
        SyncStatus.synced => 'Synced',
        SyncStatus.syncing => 'Syncing…',
        SyncStatus.conflict => 'Conflicts need attention',
        SyncStatus.noPeers => 'No peers found',
        SyncStatus.noWifi => 'Not on Wi-Fi',
        SyncStatus.error => 'Sync error',
        SyncStatus.idle => 'Idle',
      };

  Color _statusColor(SyncStatus s) => switch (s) {
        SyncStatus.synced => Colors.green,
        SyncStatus.syncing => AppTheme.primary,
        SyncStatus.conflict => Colors.amber,
        SyncStatus.noPeers => Colors.amber,
        SyncStatus.noWifi => Colors.grey,
        SyncStatus.error => Colors.red,
        SyncStatus.idle => Colors.grey,
      };
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 18, color: iconColor ?? AppTheme.textSecondary),
            const SizedBox(width: 10),
            Text(label,
                style: const TextStyle(
                    fontSize: 13, color: AppTheme.textSecondary)),
            const Spacer(),
            Text(value,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary)),
          ],
        ),
      );
}

class _PeerTile extends StatelessWidget {
  final DeviceInfo peer;
  const _PeerTile({required this.peer});

  @override
  Widget build(BuildContext context) {
    final color = peer.isOnline
        ? Colors.green
        : peer.isRecent
            ? Colors.amber
            : Colors.grey;
    final label = peer.isOnline
        ? 'Online'
        : peer.isRecent
            ? 'Recent'
            : 'Offline';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.chipBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Status dot
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                  color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            // Platform icon
            Icon(_platformIcon(peer.platform), size: 16,
                color: AppTheme.textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(peer.deviceName,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary)),
                  Text(
                    label,
                    style: TextStyle(fontSize: 11, color: color),
                  ),
                ],
              ),
            ),
            Text(
              _relativeTime(peer.lastSeen),
              style: const TextStyle(
                  fontSize: 11, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  IconData _platformIcon(String platform) => switch (platform) {
        'android' => Icons.android,
        'iOS' => Icons.apple,
        _ => Icons.devices,
      };

  String _relativeTime(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }
}

class _NoPeers extends StatelessWidget {
  const _NoPeers();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            Icon(Icons.wifi_find, size: 40, color: Colors.grey[400]),
            const SizedBox(height: 8),
            const Text('No HomeStock devices found',
                style: TextStyle(
                    fontSize: 13, color: AppTheme.textSecondary)),
            const SizedBox(height: 4),
            const Text('Make sure other devices are on the same Wi-Fi',
                style: TextStyle(
                    fontSize: 11, color: AppTheme.textSecondary)),
          ],
        ),
      );
}

// ── Sync Status Indicator (AppBar icon) ───────────────────────────────────────

class SyncStatusIcon extends ConsumerWidget {
  const SyncStatusIcon({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(syncStatusProvider);
    final status = statusAsync.valueOrNull ?? SyncStatus.idle;

    return IconButton(
      onPressed: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppTheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => const SyncStatusSheet(),
      ),
      icon: status == SyncStatus.syncing
          ? const _SpinningIcon()
          : Icon(
              _icon(status),
              color: _color(status),
              size: 22,
            ),
      tooltip: 'Sync status',
    );
  }

  IconData _icon(SyncStatus s) => switch (s) {
        SyncStatus.synced => Icons.wifi,
        SyncStatus.conflict => Icons.warning_amber_rounded,
        SyncStatus.noPeers => Icons.wifi_find,
        SyncStatus.noWifi => Icons.wifi_off,
        SyncStatus.error => Icons.sync_problem,
        _ => Icons.wifi_off,
      };

  Color _color(SyncStatus s) => switch (s) {
        SyncStatus.synced => Colors.green,
        SyncStatus.conflict => Colors.amber,
        SyncStatus.noPeers => Colors.amber,
        SyncStatus.noWifi => Colors.grey,
        SyncStatus.error => Colors.red,
        _ => Colors.grey,
      };
}

class _SpinningIcon extends StatefulWidget {
  const _SpinningIcon();

  @override
  State<_SpinningIcon> createState() => _SpinningIconState();
}

class _SpinningIconState extends State<_SpinningIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
        turns: _ctrl,
        child: const Icon(Icons.sync, color: AppTheme.primary, size: 22),
      );
}
