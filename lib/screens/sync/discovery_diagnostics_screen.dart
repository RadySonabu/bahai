import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../services/lan_sync_discovery_service.dart';
import '../../services/lan_sync_server.dart';

/// Shows real-time mDNS discovery events and lets the user add a peer
/// manually by IP address (fallback for when mDNS / mDNS is blocked).
class DiscoveryDiagnosticsScreen extends StatefulWidget {
  const DiscoveryDiagnosticsScreen({super.key});

  @override
  State<DiscoveryDiagnosticsScreen> createState() =>
      _DiscoveryDiagnosticsScreenState();
}

class _DiscoveryDiagnosticsScreenState
    extends State<DiscoveryDiagnosticsScreen> {
  final _svc = LanSyncDiscoveryService.instance;
  final _logs = <DiscoveryLogEntry>[];
  final _scrollCtrl = ScrollController();
  StreamSubscription<DiscoveryLogEntry>? _sub;

  String? _localIp;
  bool _loadingIp = true;

  @override
  void initState() {
    super.initState();
    // Seed with existing log history
    _logs.addAll(_svc.logEntries);
    // Subscribe to live events
    _sub = _svc.diagnosticStream.listen((ev) {
      if (!mounted) return;
      setState(() => _logs.add(ev));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    });
    _loadLocalIp();
  }

  Future<void> _loadLocalIp() async {
    final ip = await LanSyncDiscoveryService.localIpAddress();
    if (mounted) setState(() { _localIp = ip; _loadingIp = false; });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _restartDiscovery() async {
    setState(() => _logs.add(
        DiscoveryLogEntry('— Restarting discovery —')));
    await _svc.stop();
    await _svc.start();
  }

  void _showManualPeerDialog() {
    final ipCtrl = TextEditingController();
    final portCtrl =
        TextEditingController(text: '47891');
    String? error;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Device by IP'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Use this when mDNS discovery is blocked by your router '
                '(AP isolation). Enter the other device\'s local IP '
                'and HomeStock port.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ipCtrl,
                decoration: const InputDecoration(
                  labelText: 'IP address',
                  hintText: '192.168.1.x',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lan_outlined),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: portCtrl,
                decoration: const InputDecoration(
                  labelText: 'Port',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.settings_ethernet),
                ),
                keyboardType: TextInputType.number,
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error!,
                    style: const TextStyle(
                        color: Colors.red, fontSize: 13)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final ip = ipCtrl.text.trim();
                final port =
                    int.tryParse(portCtrl.text.trim()) ?? 47891;
                if (ip.isEmpty) {
                  setLocal(() => error = 'Enter an IP address');
                  return;
                }
                Navigator.of(ctx).pop();
                final err = await _svc.addManualPeer(ip, port);
                if (mounted && err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(err),
                      backgroundColor: Colors.red[700],
                    ),
                  );
                }
              },
              child: const Text('Connect'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final serverRunning = LanSyncServer.instance.isRunning;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Discovery Diagnostics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Clear log',
            onPressed: () => setState(() => _logs.clear()),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Restart discovery',
            onPressed: _restartDiscovery,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Status cards ─────────────────────────────────────
          _StatusRow(
            localIp: _localIp,
            loadingIp: _loadingIp,
            serverRunning: serverRunning,
            isDiscovering: _svc.isDiscovering,
            peerCount: _svc.activePeers.length,
          ),

          // ── Router warning ───────────────────────────────────
          const _RouterTip(),

          // ── Manual peer button ───────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: OutlinedButton.icon(
              onPressed: _showManualPeerDialog,
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: const Text('Add Device by IP (bypass mDNS)'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
            ),
          ),

          // ── Live log ─────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Row(
              children: [
                const Text('Live log',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                        fontSize: 12)),
                const Spacer(),
                if (_logs.isNotEmpty)
                  Text('${_logs.length} entries',
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary)),
              ],
            ),
          ),
          Expanded(
            child: _logs.isEmpty
                ? const Center(
                    child: Text('No events yet — start the app on '
                        'both devices and wait a few seconds.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 14)))
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    itemCount: _logs.length,
                    itemBuilder: (ctx, i) =>
                        _LogLine(entry: _logs[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────

class _StatusRow extends StatelessWidget {
  final String? localIp;
  final bool loadingIp;
  final bool serverRunning;
  final bool isDiscovering;
  final int peerCount;

  const _StatusRow({
    required this.localIp,
    required this.loadingIp,
    required this.serverRunning,
    required this.isDiscovering,
    required this.peerCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // This device's IP
          Row(
            children: [
              const Icon(Icons.phone_android,
                  size: 16, color: AppTheme.textSecondary),
              const SizedBox(width: 6),
              Text(
                loadingIp
                    ? 'Detecting IP…'
                    : localIp != null
                        ? 'This device: $localIp'
                        : 'Not connected to a network',
                style: const TextStyle(
                    fontSize: 13, color: AppTheme.textPrimary),
              ),
              if (localIp != null) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => Clipboard.setData(
                      ClipboardData(text: localIp!)),
                  child: const Icon(Icons.copy, size: 14,
                      color: AppTheme.textSecondary),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          // Status chips
          Wrap(
            spacing: 8,
            children: [
              _Chip(
                label: serverRunning ? 'Server ON' : 'Server OFF',
                color: serverRunning ? Colors.green : Colors.red,
              ),
              _Chip(
                label: isDiscovering ? 'Browsing' : 'Not browsing',
                color: isDiscovering ? Colors.blue : Colors.orange,
              ),
              _Chip(
                label: '$peerCount peer${peerCount == 1 ? '' : 's'}',
                color: peerCount > 0 ? Colors.green : Colors.grey,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  const _Chip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withAlpha(30),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha(80)),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12,
                color: color.withAlpha(200),
                fontWeight: FontWeight.w600)),
      );
}

class _RouterTip extends StatefulWidget {
  const _RouterTip();
  @override
  State<_RouterTip> createState() => _RouterTipState();
}

class _RouterTipState extends State<_RouterTip> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      decoration: BoxDecoration(
        color: Colors.amber[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.router_outlined,
                      size: 18, color: Colors.amber[800]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Devices not found? Check router AP isolation',
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Colors.amber[900]),
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.expand_less
                        : Icons.expand_more,
                    color: Colors.amber[700],
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Divider(height: 1),
                  SizedBox(height: 10),
                  Text(
                    'The most common reason devices don\'t see each other '
                    'is "AP Isolation" (also called Client Isolation or '
                    'Wireless Isolation) on your router.\n\n'
                    'How to check:\n'
                    '  1. Open a browser and go to your router\'s admin '
                    'page (usually 192.168.1.1 or 192.168.0.1)\n'
                    '  2. Log in (admin/admin or printed on the router)\n'
                    '  3. Look in Wi-Fi or Wireless settings\n'
                    '  4. Find "AP Isolation", "Client Isolation", or '
                    '"Station Isolation"\n'
                    '  5. Turn it OFF and save\n\n'
                    'Other things to check:\n'
                    '  • Both devices must be on the SAME Wi-Fi network '
                    '(not one on 2.4 GHz and the other on 5 GHz if they\'re separate SSIDs)\n'
                    '  • On iOS: accept the "Local Network" permission '
                    'prompt when it appears\n'
                    '  • Firewall software on either device may block port 47891\n\n'
                    'If the router setting can\'t be changed, use "Add Device by IP" above.',
                    style: TextStyle(fontSize: 12, height: 1.5),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LogLine extends StatelessWidget {
  final DiscoveryLogEntry entry;
  const _LogLine({required this.entry});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(
          entry.toString(),
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 11.5,
            color: entry.isError ? Colors.red[700] : AppTheme.textPrimary,
          ),
        ),
      );
}
