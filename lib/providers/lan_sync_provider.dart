import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/item.dart';
import '../data/models/room.dart';
import '../data/models/floor.dart';
import '../data/models/user.dart';
import '../data/models/sync/device_info.dart';
import '../data/models/sync/sync_conflict.dart';
import '../data/repositories/sync_repository.dart';
import '../services/lan_sync_discovery_service.dart';
import '../services/lan_sync_server.dart';
import '../services/sync_engine.dart';

// ── Singleton service providers ───────────────────────────────────────────────

final syncRepoProvider = Provider<SyncRepository>(
  (_) => SyncRepository.instance,
);

final syncEngineProvider = Provider<SyncEngine>(
  (_) => SyncEngine.instance,
);

final discoveryServiceProvider = Provider<LanSyncDiscoveryService>(
  (_) => LanSyncDiscoveryService.instance,
);

final lanSyncServerProvider = Provider<LanSyncServer>(
  (_) => LanSyncServer.instance,
);

// ── Live streams ──────────────────────────────────────────────────────────────

final syncStatusProvider = StreamProvider<SyncStatus>((ref) =>
    ref.watch(syncEngineProvider).statusStream);

final activePeersProvider = StreamProvider<List<DeviceInfo>>((ref) =>
    ref.watch(discoveryServiceProvider).activePeersStream);

final knownDevicesProvider =
    StreamProvider<List<DeviceInfo>>((ref) async* {
  final repo = ref.watch(syncRepoProvider);
  yield repo.knownDevices;
  await for (final _ in Stream.periodic(const Duration(seconds: 30))) {
    yield repo.knownDevices;
  }
});

// ── Pending conflicts ─────────────────────────────────────────────────────────

final pendingConflictsProvider =
    StateNotifierProvider<ConflictsNotifier, List<SyncConflict>>(
  ConflictsNotifier.new,
);

final conflictCountProvider = Provider<int>((ref) =>
    ref.watch(pendingConflictsProvider).length);

class ConflictsNotifier extends StateNotifier<List<SyncConflict>> {
  ConflictsNotifier(this._ref) : super([]) {
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  final Ref _ref;
  Timer? _timer;

  SyncRepository get _repo => _ref.read(syncRepoProvider);

  void _load() {
    if (mounted) state = _repo.pendingConflicts;
  }

  void refresh() => _load();

  /// Resolve a single conflict — [keepLocal] true = keep this device's data.
  Future<void> resolve(SyncConflict conflict, bool keepLocal) async {
    if (!keepLocal) {
      await _applyRemoteVersion(conflict.entityType, conflict.remoteVersion);
    }
    await _repo.removeConflict(conflict.id);
    _load();
    _notifyPeer(conflict, keepLocal);
  }

  /// Bulk resolve all pending conflicts.
  Future<void> resolveAll(bool keepLocal) async {
    final all = List<SyncConflict>.from(state);
    for (final c in all) {
      await resolve(c, keepLocal);
    }
  }

  Future<void> _applyRemoteVersion(
      String entityType, Map<String, dynamic> data) async {
    try {
      switch (entityType) {
        case 'item':
          await _repo.saveItem(Item.fromJson(data));
        case 'room':
          await _repo.saveRoom(Room.fromJson(data));
        case 'floor':
          await _repo.saveFloor(Floor.fromJson(data));
        case 'user':
          await _repo.saveUser(User.fromJson(data));
      }
    } catch (e) {
      // ignore parse errors
    }
  }

  void _notifyPeer(SyncConflict conflict, bool keepLocal) {
    try {
      final peer = _repo.deviceById(conflict.remoteDeviceId);
      if (peer == null) return;
      _ref
          .read(syncEngineProvider)
          .notifyPeerConflictResolved(peer, conflict, keepLocal);
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

// ── Sync settings ─────────────────────────────────────────────────────────────

class SyncSettings {
  final bool enabled;
  final int intervalMinutes;
  final int serverPort;
  const SyncSettings({
    required this.enabled,
    required this.intervalMinutes,
    required this.serverPort,
  });
}

final syncSettingsProvider =
    StateNotifierProvider<SyncSettingsNotifier, SyncSettings>(
  SyncSettingsNotifier.new,
);

class SyncSettingsNotifier extends StateNotifier<SyncSettings> {
  SyncSettingsNotifier(this._ref)
      : super(_fromRepo(_ref.read(syncRepoProvider)));

  final Ref _ref;
  SyncRepository get _repo => _ref.read(syncRepoProvider);

  static SyncSettings _fromRepo(SyncRepository r) => SyncSettings(
        enabled: r.syncEnabled,
        intervalMinutes: r.syncIntervalMinutes,
        serverPort: r.serverPort,
      );

  void setEnabled(bool v) {
    _repo.syncEnabled = v;
    state = SyncSettings(
        enabled: v,
        intervalMinutes: state.intervalMinutes,
        serverPort: state.serverPort);
    final engine = _ref.read(syncEngineProvider);
    v ? engine.startForegroundSync() : engine.stopForegroundSync();
  }

  void setInterval(int minutes) {
    _repo.syncIntervalMinutes = minutes;
    state = SyncSettings(
        enabled: state.enabled,
        intervalMinutes: minutes,
        serverPort: state.serverPort);
    _ref.read(syncEngineProvider).restartWithNewInterval();
  }

  void setPort(int port) {
    _repo.serverPort = port;
    state = SyncSettings(
        enabled: state.enabled,
        intervalMinutes: state.intervalMinutes,
        serverPort: port);
    // Port change takes effect on next server restart
  }
}
