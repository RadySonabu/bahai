import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:bonsoir/bonsoir.dart';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../data/models/sync/device_info.dart';
import '../data/repositories/sync_repository.dart';

/// A single diagnostic log entry emitted by [LanSyncDiscoveryService].
class DiscoveryLogEntry {
  final DateTime time;
  final String message;
  final bool isError;

  DiscoveryLogEntry(this.message, {this.isError = false})
      : time = DateTime.now();

  @override
  String toString() {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    return '[$h:$m:$s] ${isError ? '⚠ ' : ''}$message';
  }
}

/// Handles mDNS service registration (advertising) and discovery (browsing).
///
/// Uses the `bonsoir` package which supports both advertising and browsing
/// on Android and iOS (multicast_dns only supports browsing).
///
/// iOS requirements (add to Info.plist):
///   NSLocalNetworkUsageDescription — explain why local network is needed
///   NSBonjourServices — ['_homestock._tcp']
///
/// Android requirements (add to AndroidManifest.xml):
///   uses-permission android:name="android.permission.CHANGE_WIFI_MULTICAST_STATE"
class LanSyncDiscoveryService {
  LanSyncDiscoveryService._();
  static final LanSyncDiscoveryService instance = LanSyncDiscoveryService._();

  BonsoirBroadcast? _broadcast;
  BonsoirDiscovery? _discovery;
  StreamSubscription? _discoverySub;
  Timer? _cleanupTimer;

  final _peersController =
      StreamController<List<DeviceInfo>>.broadcast();
  final _diagController =
      StreamController<DiscoveryLogEntry>.broadcast();

  // In-memory event log (last 100 entries) for the diagnostics screen
  final List<DiscoveryLogEntry> _log = [];
  List<DiscoveryLogEntry> get logEntries => List.unmodifiable(_log);

  /// Stream of currently active peers (seen in last 10 minutes).
  Stream<List<DeviceInfo>> get activePeersStream =>
      _peersController.stream;

  /// Real-time diagnostic log stream.
  Stream<DiscoveryLogEntry> get diagnosticStream => _diagController.stream;

  /// All currently tracked active peers.
  List<DeviceInfo> get activePeers => _activePeers.values.toList();

  bool _isDiscovering = false;
  bool get isDiscovering => _isDiscovering;

  final Map<String, DeviceInfo> _activePeers = {};
  final SyncRepository _repo = SyncRepository.instance;

  void _emit(String msg, {bool error = false}) {
    final entry = DiscoveryLogEntry(msg, isError: error);
    _log.add(entry);
    if (_log.length > 100) _log.removeAt(0);
    _diagController.add(entry);
    debugPrint('[LanSync] ${error ? "⚠ " : ""}$msg');
  }

  // ── Start ────────────────────────────────────────────────

  Future<void> start() async {
    if (_isDiscovering) {
      _emit('Already running — skipping restart');
      return;
    }

    final ip = await localIpAddress();
    _emit(ip != null
        ? 'Starting  •  This device: $ip:${_repo.serverPort}'
        : 'Starting  •  Could not determine local IP (not on a network?)',
        error: ip == null);

    await _startAdvertising();
    await _startBrowsing();
    _startCleanupTimer();
    _isDiscovering = true;
  }

  Future<void> _startAdvertising() async {
    try {
      // Attribute keys must be ≤9 chars per RFC 6763 best practice.
      final service = BonsoirService(
        name: '${_repo.deviceName}-${_repo.deviceId.substring(0, 8)}',
        type: AppConstants.mdnsServiceType,
        port: _repo.serverPort,
        attributes: {
          'devId':   _repo.deviceId,
          'devName': _repo.deviceName,
          'plt':     defaultTargetPlatform.name,
          'ver':     AppConstants.version,
        },
      );
      _broadcast = BonsoirBroadcast(service: service);
      await _broadcast!.initialize();
      await _broadcast!.start();
      _emit('Advertising as "${service.name}"');
    } catch (e) {
      _emit('Advertising failed: $e', error: true);
    }
  }

  Future<void> _startBrowsing() async {
    try {
      _discovery = BonsoirDiscovery(type: AppConstants.mdnsServiceType);
      await _discovery!.initialize();

      _discoverySub = _discovery!.eventStream!.listen((event) {
        switch (event) {
          case BonsoirDiscoveryStartedEvent():
            _emit('Browse started for ${AppConstants.mdnsServiceType}');
          case BonsoirDiscoveryServiceFoundEvent():
            _emit('Found service: "${event.service.name}" — resolving…');
            event.service.resolve(_discovery!.serviceResolver);
          case BonsoirDiscoveryServiceResolvedEvent():
            _emit('Resolved: "${event.service.name}" '
                '@ ${event.service.host}:${event.service.port}  '
                'attrs=${event.service.attributes}');
            _onServiceResolved(event.service);
          case BonsoirDiscoveryServiceUpdatedEvent():
            _emit('Updated: "${event.service.name}"');
            _onServiceResolved(event.service);
          case BonsoirDiscoveryServiceLostEvent():
            _emit('Lost: "${event.service.name}"');
            _onServiceLost(event.service);
          case BonsoirDiscoveryServiceResolveFailedEvent():
            _emit('Resolve failed for a service', error: true);
          case BonsoirDiscoveryStoppedEvent():
            _emit('Browse stopped');
          default:
            break;
        }
      });

      await _discovery!.start();
      _emit('Browsing for ${AppConstants.mdnsServiceType}');
    } catch (e) {
      _emit('Discovery init failed: $e', error: true);
    }
  }

  void _onServiceResolved(BonsoirService svc) {
    try {
      final attrs = svc.attributes;

      // Support both the shortened keys (new) and the full keys (old builds).
      final peerId   = attrs['devId']   ?? attrs['deviceId'];
      final peerName = attrs['devName'] ?? attrs['deviceName'] ?? svc.name;
      final platform = attrs['plt']     ?? attrs['platform']   ?? 'other';
      final appVer   = attrs['ver']     ?? attrs['appVersion'];

      if (peerId == null) {
        _emit('Resolved service has no devId — ignored.  attrs=$attrs',
            error: true);
        return;
      }
      if (peerId == _repo.deviceId) {
        _emit('Skipping self-advertisement');
        return;
      }

      final info = DeviceInfo(
        deviceId:   peerId,
        deviceName: peerName,
        platform:   platform,
        lastSeen:   DateTime.now(),
        ipAddress:  svc.host ?? '',
        port:       svc.port,
        appVersion: appVer,
      );

      _activePeers[peerId] = info;
      _repo.upsertDevice(info);
      _emitPeers();
      _emit('✓ Peer: $peerName  ${info.ipAddress}:${info.port}');
    } catch (e) {
      _emit('Error processing resolved service: $e', error: true);
    }
  }

  void _onServiceLost(BonsoirService svc) {
    final attrs = svc.attributes;
    final peerId = attrs['devId'] ?? attrs['deviceId'];
    if (peerId != null) {
      _activePeers.remove(peerId);
      _emitPeers();
    }
  }

  // ── Manual peer (mDNS fallback) ──────────────────────────

  /// Connect directly to [ipAddress]:[port] without mDNS.
  /// Returns null on success, or an error message string on failure.
  Future<String?> addManualPeer(String ipAddress, int port) async {
    _emit('Trying manual peer at $ipAddress:$port…');
    HttpClient? client;
    try {
      client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 5);
      final uri = Uri.parse('http://$ipAddress:$port/info');
      final req = await client.getUrl(uri);
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      client.close(force: true);

      if (res.statusCode != 200) {
        return 'Server at $ipAddress:$port returned ${res.statusCode}';
      }

      final json = jsonDecode(body) as Map<String, dynamic>;
      final info = DeviceInfo(
        deviceId:   json['deviceId']   as String? ?? 'manual-$ipAddress',
        deviceName: json['deviceName'] as String? ?? ipAddress,
        platform:   json['platform']   as String? ?? 'other',
        lastSeen:   DateTime.now(),
        ipAddress:  ipAddress,
        port:       port,
        appVersion: json['appVersion'] as String?,
      );
      _activePeers[info.deviceId] = info;
      _repo.upsertDevice(info);
      _emitPeers();
      _emit('✓ Manual peer added: ${info.deviceName} @ $ipAddress:$port');
      return null;
    } catch (e) {
      client?.close(force: true);
      final msg = 'Cannot reach $ipAddress:$port — $e';
      _emit(msg, error: true);
      return msg;
    }
  }

  // ── Helpers ──────────────────────────────────────────────

  /// Returns the first non-loopback IPv4 address of this device, or null.
  static Future<String?> localIpAddress() async {
    try {
      final interfaces = await NetworkInterface.list(
          type: InternetAddressType.IPv4,
          includeLinkLocal: false);
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) return addr.address;
        }
      }
    } catch (_) {}
    return null;
  }

  void _startCleanupTimer() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      final cutoff = DateTime.now().subtract(const Duration(minutes: 10));
      _activePeers.removeWhere((_, d) => d.lastSeen.isBefore(cutoff));
      _emitPeers();
    });
  }

  void _emitPeers() =>
      _peersController.add(_activePeers.values.toList());

  // ── Stop ─────────────────────────────────────────────────

  Future<void> stop() async {
    _isDiscovering = false;
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
    await _discoverySub?.cancel();
    _discoverySub = null;
    try { await _discovery?.stop(); } catch (_) {}
    try { await _broadcast?.stop(); } catch (_) {}
    _discovery = null;
    _broadcast = null;
    _activePeers.clear();
    _emitPeers();
    _emit('Discovery stopped');
  }

  void dispose() {
    stop();
    _peersController.close();
    _diagController.close();
  }
}
