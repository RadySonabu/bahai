import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../data/models/item.dart';
import '../data/models/room.dart';
import '../data/models/floor.dart';
import '../data/models/user.dart';
import '../data/models/activity_log.dart';
import '../data/models/sync/device_info.dart';
import '../data/models/sync/sync_conflict.dart';
import '../data/models/sync/sync_manifest.dart';
import '../data/repositories/sync_repository.dart';
import 'lan_sync_discovery_service.dart';
import 'notification_service.dart';

enum SyncStatus {
  idle,      // no sync running
  syncing,   // sync in progress
  synced,    // last sync succeeded
  conflict,  // unresolved conflicts exist
  noPeers,   // no peers discovered
  noWifi,    // not on Wi-Fi
  error,     // last sync failed with error
}

/// Orchestrates periodic LAN sync:
/// connectivity check → peer discovery → manifest diff → pull/push → conflicts.
class SyncEngine {
  SyncEngine._();
  static final SyncEngine instance = SyncEngine._();

  final SyncRepository _repo = SyncRepository.instance;
  final LanSyncDiscoveryService _discovery =
      LanSyncDiscoveryService.instance;

  Timer? _timer;
  bool _syncing = false;
  String? _lastError;

  final _statusController =
      StreamController<SyncStatus>.broadcast();

  Stream<SyncStatus> get statusStream => _statusController.stream;
  SyncStatus _status = SyncStatus.idle;
  SyncStatus get status => _status;
  String? get lastError => _lastError;

  void _emit(SyncStatus s) {
    _status = s;
    _statusController.add(s);
  }

  // ── Foreground periodic sync ──────────────────────────────

  void startForegroundSync() {
    _stopTimer();
    final minutes = _repo.syncIntervalMinutes.clamp(1, 60);
    _timer = Timer.periodic(Duration(minutes: minutes), (_) => sync());
    debugPrint('[SyncEngine] Foreground sync every ${minutes}m');
  }

  void stopForegroundSync() {
    _stopTimer();
    _emit(SyncStatus.idle);
  }

  void restartWithNewInterval() {
    if (_timer != null) startForegroundSync();
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  // ── Main sync entry point ─────────────────────────────────

  Future<void> sync() async {
    if (_syncing || !_repo.syncEnabled) return;
    _syncing = true;
    _emit(SyncStatus.syncing);
    try {
      // 1. Wi-Fi check
      final connectivity = await Connectivity().checkConnectivity();
      if (!connectivity.contains(ConnectivityResult.wifi)) {
        _emit(SyncStatus.noWifi);
        return;
      }

      // 2. Peers
      final peers = _discovery.activePeers;
      if (peers.isEmpty) {
        _emit(SyncStatus.noPeers);
        return;
      }

      // 3. Sync each peer concurrently, ignoring individual failures
      await Future.wait(
        peers.map((p) => _syncWithPeer(p).catchError((e) {
          debugPrint('[SyncEngine] Peer ${p.deviceName} failed: $e');
        })),
      );

      // 4. Persist last-sync timestamp
      _repo.lastSyncAt = DateTime.now();

      // 5. Status
      _emit(_repo.pendingConflictCount > 0
          ? SyncStatus.conflict
          : SyncStatus.synced);
    } catch (e) {
      _lastError = e.toString();
      _emit(SyncStatus.error);
    } finally {
      _syncing = false;
    }
  }

  // ── Per-peer sync ─────────────────────────────────────────

  Future<void> _syncWithPeer(DeviceInfo peer) async {
    final base = 'http://${peer.ipAddress}:${peer.port}';
    final token = _repo.householdToken;
    final authHeaders = {
      AppConstants.syncTokenHeader: token,
      HttpHeaders.contentTypeHeader: 'application/json',
    };
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      // a. Handshake — no auth required for /info
      final infoBody = await _get(client, '$base/info', {});
      if (infoBody == null) return;
      if (infoBody['error'] == 'forbidden') {
        debugPrint('[SyncEngine] ${peer.deviceName}: 403 — different household');
        return;
      }

      // b. Manifest
      final manifestBody =
          await _get(client, '$base/sync/manifest', authHeaders);
      if (manifestBody == null) return;

      final peerManifest = SyncManifest.fromJson(
          manifestBody.cast<String, dynamic>());
      final localManifest = _repo.buildManifest();
      final lastSync = _repo.lastSyncWithPeer(peer.deviceId);

      // c. Apply peer deletions
      for (final del in peerManifest.deletedRecords) {
        final alreadyKnown = _repo.allDeletedRecords
            .any((r) => r.entityId == del.entityId &&
                r.entityType == del.entityType);
        if (!alreadyKnown) {
          await _applyDeletion(del.entityType, del.entityId);
        }
      }

      // d. Calculate what to pull (peer has newer) and push (we have newer)
      final toPull =
          _computeDiff(peerManifest, localManifest);
      final toPush =
          _computeDiff(localManifest, peerManifest);

      // e. Pull from peer
      if (_anyIds(toPull)) {
        final pullBody = await _get(
            client, _buildDataUrl(base, toPull), authHeaders);
        if (pullBody != null) {
          await _applyPulledData(pullBody, peer, lastSync);
        }
      }

      // f. Push to peer
      if (_anyIds(toPush)) {
        final payload = _buildPushPayload(toPush);
        await _post(client, '$base/sync/push', authHeaders,
            jsonEncode(payload));
      }

      // g. Record successful sync with this peer
      _repo.setLastSyncWithPeer(peer.deviceId, DateTime.now());
      await _repo.upsertDevice(peer.copyWith(lastSeen: DateTime.now()));
    } finally {
      client.close(force: true);
    }
  }

  // ── Diff: IDs in `source` that are absent or older in `target` ───────

  _SyncDiff _computeDiff(SyncManifest source, SyncManifest target) {
    List<String> newerIds(
        List<ManifestEntry> src, List<ManifestEntry> tgt) {
      final tgtMap = {for (final e in tgt) e.id: e.updatedAt};
      return src
          .where((e) {
            final local = tgtMap[e.id];
            return local == null || e.updatedAt.isAfter(local);
          })
          .map((e) => e.id)
          .toList();
    }

    return _SyncDiff(
      itemIds: newerIds(source.items, target.items),
      roomIds: newerIds(source.rooms, target.rooms),
      floorIds: newerIds(source.floors, target.floors),
      userIds: newerIds(source.users, target.users),
      logIds: newerIds(source.activityLogs, target.activityLogs),
    );
  }

  bool _anyIds(_SyncDiff d) =>
      d.itemIds.isNotEmpty ||
      d.roomIds.isNotEmpty ||
      d.floorIds.isNotEmpty ||
      d.userIds.isNotEmpty ||
      d.logIds.isNotEmpty;

  String _buildDataUrl(String base, _SyncDiff d) {
    final q = <String>[];
    if (d.itemIds.isNotEmpty) q.add('itemIds=${d.itemIds.join(',')}');
    if (d.roomIds.isNotEmpty) q.add('roomIds=${d.roomIds.join(',')}');
    if (d.floorIds.isNotEmpty) q.add('floorIds=${d.floorIds.join(',')}');
    if (d.userIds.isNotEmpty) q.add('userIds=${d.userIds.join(',')}');
    if (d.logIds.isNotEmpty) q.add('logIds=${d.logIds.join(',')}');
    return '$base/sync/data?${q.join('&')}';
  }

  // ── Apply pulled data ─────────────────────────────────────

  Future<void> _applyPulledData(
    Map<String, dynamic> body,
    DeviceInfo peer,
    DateTime? lastSync,
  ) async {
    final now = DateTime.now();

    // Items
    for (final raw in (body['items'] as List? ?? [])) {
      final m = (raw as Map).cast<String, dynamic>();
      try {
        final remote = Item.fromJson(m);
        final local = _repo.itemById(remote.id);
        if (local != null &&
            lastSync != null &&
            local.updatedAt.isAfter(lastSync)) {
          // Both sides modified since last sync → conflict
          _addConflict('item', local.id, local.name,
              local.toJson(), m, local.updatedAt, remote.updatedAt, peer);
        } else {
          remote.lastSyncedAt = now;
          remote.deviceOriginId ??= peer.deviceId;
          await _repo.saveItem(remote);
        }
      } catch (e) {
        debugPrint('[SyncEngine] Item import error: $e');
      }
    }

    // Rooms
    for (final raw in (body['rooms'] as List? ?? [])) {
      final m = (raw as Map).cast<String, dynamic>();
      try {
        final remote = Room.fromJson(m);
        final local = _repo.roomById(remote.id);
        final localUpdated = local?.updatedAt ?? local?.createdAt;
        if (local != null &&
            lastSync != null &&
            localUpdated != null &&
            localUpdated.isAfter(lastSync)) {
          _addConflict('room', local.id, local.name,
              local.toJson(), m, localUpdated,
              remote.updatedAt ?? remote.createdAt, peer);
        } else {
          remote.lastSyncedAt = now;
          remote.deviceOriginId ??= peer.deviceId;
          await _repo.saveRoom(remote);
        }
      } catch (e) {
        debugPrint('[SyncEngine] Room import error: $e');
      }
    }

    // Floors
    for (final raw in (body['floors'] as List? ?? [])) {
      final m = (raw as Map).cast<String, dynamic>();
      try {
        final remote = Floor.fromJson(m);
        final local = _repo.floorById(remote.id);
        final localUpdated = local?.updatedAt ?? local?.createdAt;
        if (local != null &&
            lastSync != null &&
            localUpdated != null &&
            localUpdated.isAfter(lastSync)) {
          _addConflict('floor', local.id, local.name,
              local.toJson(), m, localUpdated,
              remote.updatedAt ?? remote.createdAt, peer);
        } else {
          remote.lastSyncedAt = now;
          remote.deviceOriginId ??= peer.deviceId;
          await _repo.saveFloor(remote);
        }
      } catch (e) {
        debugPrint('[SyncEngine] Floor import error: $e');
      }
    }

    // Users
    for (final raw in (body['users'] as List? ?? [])) {
      final m = (raw as Map).cast<String, dynamic>();
      try {
        final remote = User.fromJson(m);
        final local = _repo.userById(remote.id);
        final localUpdated = local?.updatedAt ?? local?.createdAt;
        if (local != null &&
            lastSync != null &&
            localUpdated != null &&
            localUpdated.isAfter(lastSync)) {
          _addConflict('user', local.id, local.name,
              local.toJson(), m, localUpdated,
              remote.updatedAt ?? remote.createdAt, peer);
        } else {
          remote.lastSyncedAt = now;
          remote.deviceOriginId ??= peer.deviceId;
          await _repo.saveUser(remote);
        }
      } catch (e) {
        debugPrint('[SyncEngine] User import error: $e');
      }
    }

    // Activity logs — append-only, never conflicts
    for (final raw in (body['activityLogs'] as List? ?? [])) {
      final m = (raw as Map).cast<String, dynamic>();
      try {
        if (_repo.logById(m['id'] as String) == null) {
          await _repo.saveLog(ActivityLog.fromJson(m));
        }
      } catch (e) {
        debugPrint('[SyncEngine] Log import error: $e');
      }
    }
  }

  // ── Build push payload ────────────────────────────────────

  Map<String, dynamic> _buildPushPayload(_SyncDiff ids) => {
        'items': ids.itemIds
            .map((id) => _repo.itemById(id)?.toJson())
            .whereType<Map>()
            .toList(),
        'rooms': ids.roomIds
            .map((id) => _repo.roomById(id)?.toJson())
            .whereType<Map>()
            .toList(),
        'floors': ids.floorIds
            .map((id) => _repo.floorById(id)?.toJson())
            .whereType<Map>()
            .toList(),
        'users': ids.userIds
            .map((id) => _repo.userById(id)?.toJson())
            .whereType<Map>()
            .toList(),
        'activityLogs': ids.logIds
            .map((id) => _repo.logById(id)?.toJson())
            .whereType<Map>()
            .toList(),
        'deletedRecords': _repo.allDeletedRecords
            .map((d) => d.toJson())
            .toList(),
      };

  // ── Apply a remote deletion locally ──────────────────────

  Future<void> _applyDeletion(
      String entityType, String entityId) async {
    switch (entityType) {
      case 'item':
        await _repo.deleteItem(entityId);
      case 'room':
        await _repo.deleteRoom(entityId);
      case 'floor':
        await _repo.deleteFloor(entityId);
      case 'user':
        await _repo.deleteUser(entityId);
    }
  }

  // ── Conflict tracking ─────────────────────────────────────

  void _addConflict(
    String entityType,
    String entityId,
    String entityName,
    Map<String, dynamic> localJson,
    Map<String, dynamic> remoteJson,
    DateTime localUpdatedAt,
    DateTime remoteUpdatedAt,
    DeviceInfo peer,
  ) {
    if (_repo.pendingConflicts
        .any((c) => c.entityId == entityId && c.entityType == entityType)) {
      return; // already tracked
    }
    final conflict = SyncConflict(
      id: '${entityType}_${entityId}_${DateTime.now().millisecondsSinceEpoch}',
      entityType: entityType,
      entityId: entityId,
      entityName: entityName,
      localVersion: localJson,
      remoteVersion: remoteJson,
      localUpdatedAt: localUpdatedAt,
      remoteUpdatedAt: remoteUpdatedAt,
      remoteDeviceId: peer.deviceId,
      remoteDeviceName: peer.deviceName,
      detectedAt: DateTime.now(),
    );
    _repo.addConflict(conflict).then((_) {
      NotificationService().showSyncConflict(_repo.pendingConflictCount);
    });
  }

  // ── HTTP helpers ──────────────────────────────────────────

  Future<Map<String, dynamic>?> _get(
    HttpClient client,
    String url,
    Map<String, String> headers,
  ) async {
    try {
      final req = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      headers.forEach((k, v) => req.headers.set(k, v));
      final resp = await req.close().timeout(const Duration(seconds: 10));
      if (resp.statusCode == 403) return {'error': 'forbidden'};
      if (resp.statusCode != 200) return null;
      final body = await resp.transform(utf8.decoder).join();
      return jsonDecode(body) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[SyncEngine] GET $url: $e');
      return null;
    }
  }

  Future<void> _post(
    HttpClient client,
    String url,
    Map<String, String> headers,
    String body,
  ) async {
    try {
      final req = await client
          .postUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      headers.forEach((k, v) => req.headers.set(k, v));
      req.write(body);
      await (await req.close().timeout(const Duration(seconds: 10)))
          .drain<void>();
    } catch (e) {
      debugPrint('[SyncEngine] POST $url: $e');
    }
  }

  /// Notifies a peer that we resolved a conflict on our side.
  Future<void> notifyPeerConflictResolved(
    DeviceInfo peer,
    SyncConflict conflict,
    bool keepLocal,
  ) async {
    final base = 'http://${peer.ipAddress}:${peer.port}';
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 5);
    try {
      await _post(
        client,
        '$base/sync/conflict-resolve',
        {
          AppConstants.syncTokenHeader: _repo.householdToken,
          HttpHeaders.contentTypeHeader: 'application/json',
        },
        jsonEncode({
          'entityType': conflict.entityType,
          'entityId': conflict.entityId,
          'chosenVersion': keepLocal ? 'local' : 'remote',
          if (!keepLocal) 'data': conflict.localVersion,
        }),
      );
    } catch (_) {
      // Best-effort — ignore failures
    } finally {
      client.close(force: true);
    }
  }

  void dispose() {
    _stopTimer();
    _statusController.close();
  }
}

class _SyncDiff {
  final List<String> itemIds;
  final List<String> roomIds;
  final List<String> floorIds;
  final List<String> userIds;
  final List<String> logIds;

  const _SyncDiff({
    required this.itemIds,
    required this.roomIds,
    required this.floorIds,
    required this.userIds,
    required this.logIds,
  });
}
