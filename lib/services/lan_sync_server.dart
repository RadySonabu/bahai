import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import '../core/constants/app_constants.dart';
import '../data/models/item.dart';
import '../data/models/room.dart';
import '../data/models/floor.dart';
import '../data/models/user.dart';
import '../data/models/activity_log.dart';
import '../data/models/sync/sync_conflict.dart';
import '../data/repositories/sync_repository.dart';

// NOTE: No encryption — LAN only. Future improvement: add TLS via SecurityContext.

/// Embedded HTTP server that exposes the sync REST API.
/// All endpoints except GET /info require the X-HomeStock-Token header.
class LanSyncServer {
  LanSyncServer._();
  static final LanSyncServer instance = LanSyncServer._();

  HttpServer? _server;
  bool get isRunning => _server != null;

  final SyncRepository _repo = SyncRepository.instance;

  // ── Lifecycle ─────────────────────────────────────────────

  Future<void> start() async {
    if (_server != null) return;
    try {
      final router = Router()
        ..get('/info', _handleInfo)
        ..get('/sync/manifest', _authMiddleware(_handleManifest))
        ..get('/sync/data', _authMiddleware(_handleData))
        ..post('/sync/push', _authMiddleware(_handlePush))
        ..post('/sync/conflict-resolve',
            _authMiddleware(_handleConflictResolve))
        ..post('/sync/pair', _handlePair);

      final handler = const Pipeline()
          .addMiddleware(_corsMiddleware())
          .addHandler(router.call);

      _server = await shelf_io.serve(
        handler,
        InternetAddress.anyIPv4,
        _repo.serverPort,
      );
      _server!.autoCompress = true;
      debugPrint(
          '[LanSyncServer] Listening on port ${_repo.serverPort}');
    } catch (e) {
      debugPrint('[LanSyncServer] Failed to start: $e');
    }
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
    debugPrint('[LanSyncServer] Stopped');
  }

  // ── CORS middleware ───────────────────────────────────────

  Middleware _corsMiddleware() => (Handler inner) {
        return (Request req) async {
          final resp = await inner(req);
          return resp.change(headers: {
            'Access-Control-Allow-Origin': '*',
            ...resp.headers,
          });
        };
      };

  // ── Auth middleware ───────────────────────────────────────

  Handler _authMiddleware(Handler inner) => (Request req) {
        final token = req.headers[AppConstants.syncTokenHeader];
        if (token != _repo.householdToken) {
          return Response.forbidden(
              jsonEncode({'error': 'Invalid or missing token'}),
              headers: {'Content-Type': 'application/json'});
        }
        return inner(req);
      };

  // ── GET /info ────────────────────────────────────────────

  Response _handleInfo(Request req) {
    final body = jsonEncode({
      'deviceId': _repo.deviceId,
      'deviceName': _repo.deviceName,
      'platform': defaultTargetPlatform.name,
      'appVersion': AppConstants.version,
      'lastSyncAt': _repo.lastSyncAt?.toIso8601String(),
    });
    return Response.ok(body,
        headers: {'Content-Type': 'application/json'});
  }

  // ── GET /sync/manifest ────────────────────────────────────

  Response _handleManifest(Request req) {
    final manifest = _repo.buildManifest();
    return Response.ok(manifest.toJsonString(),
        headers: {'Content-Type': 'application/json'});
  }

  // ── GET /sync/data ────────────────────────────────────────

  Response _handleData(Request req) {
    final params = req.requestedUri.queryParameters;

    List<String> parseIds(String key) => params[key]
            ?.split(',')
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];

    final itemIds = parseIds('itemIds');
    final roomIds = parseIds('roomIds');
    final floorIds = parseIds('floorIds');
    final userIds = parseIds('userIds');
    final logIds = parseIds('logIds');

    final body = jsonEncode({
      'items': itemIds
          .map((id) => _repo.itemById(id)?.toJson())
          .whereType<Map>()
          .toList(),
      'rooms': roomIds
          .map((id) => _repo.roomById(id)?.toJson())
          .whereType<Map>()
          .toList(),
      'floors': floorIds
          .map((id) => _repo.floorById(id)?.toJson())
          .whereType<Map>()
          .toList(),
      'users': userIds
          .map((id) => _repo.userById(id)?.toJson())
          .whereType<Map>()
          .toList(),
      'activityLogs': logIds
          .map((id) => _repo.logById(id)?.toJson())
          .whereType<Map>()
          .toList(),
    });

    return Response.ok(body,
        headers: {'Content-Type': 'application/json'});
  }

  // ── POST /sync/push ───────────────────────────────────────

  Future<Response> _handlePush(Request req) async {
    try {
      final body =
          jsonDecode(await req.readAsString()) as Map<String, dynamic>;

      final accepted = <String>[];
      final conflicted = <String>[];

      // Items
      for (final raw in (body['items'] as List? ?? [])) {
        final remote = Item.fromJson(raw as Map<String, dynamic>);
        final result = await _mergeItem(remote);
        if (result == _MergeResult.accepted) {
          accepted.add(remote.id);
        } else if (result == _MergeResult.conflict) {
          conflicted.add(remote.id);
        }
      }

      // Rooms
      for (final raw in (body['rooms'] as List? ?? [])) {
        final remote = Room.fromJson(raw as Map<String, dynamic>);
        final result = await _mergeRoom(remote);
        if (result == _MergeResult.accepted) accepted.add(remote.id);
        if (result == _MergeResult.conflict) conflicted.add(remote.id);
      }

      // Floors
      for (final raw in (body['floors'] as List? ?? [])) {
        final remote = Floor.fromJson(raw as Map<String, dynamic>);
        final result = await _mergeFloor(remote);
        if (result == _MergeResult.accepted) accepted.add(remote.id);
        if (result == _MergeResult.conflict) conflicted.add(remote.id);
      }

      // Users
      for (final raw in (body['users'] as List? ?? [])) {
        final remote = User.fromJson(raw as Map<String, dynamic>);
        final result = await _mergeUser(remote);
        if (result == _MergeResult.accepted) accepted.add(remote.id);
        if (result == _MergeResult.conflict) conflicted.add(remote.id);
      }

      // Activity logs (append-only — never conflicts)
      for (final raw in (body['activityLogs'] as List? ?? [])) {
        final log = ActivityLog.fromJson(raw as Map<String, dynamic>);
        if (_repo.logById(log.id) == null) {
          await _repo.saveLog(log);
          accepted.add(log.id);
        }
      }

      // Apply deletions from peer
      for (final raw in (body['deletedRecords'] as List? ?? [])) {
        final map = raw as Map<String, dynamic>;
        final entityType = map['entityType'] as String;
        final entityId = map['entityId'] as String;
        await _applyRemoteDeletion(entityType, entityId);
      }

      // Household token (pairing initial sync)
      if (body['householdToken'] != null) {
        final token = body['householdToken'] as String;
        if (!_repo.hasHouseholdToken) {
          _repo.householdToken = token;
        }
      }

      return Response.ok(
          jsonEncode({'accepted': accepted, 'conflicted': conflicted}),
          headers: {'Content-Type': 'application/json'});
    } catch (e) {
      debugPrint('[LanSyncServer] Push error: $e');
      return Response.internalServerError(
          body: jsonEncode({'error': e.toString()}));
    }
  }

  // ── POST /sync/pair ───────────────────────────────────────

  Future<Response> _handlePair(Request req) async {
    // Receives a pairing request — the UI layer handles accept/reject
    // by listening to the pairingRequestController stream.
    try {
      final body =
          jsonDecode(await req.readAsString()) as Map<String, dynamic>;
      final requestingDeviceId = body['deviceId'] as String?;
      final requestingDeviceName = body['deviceName'] as String?;
      if (requestingDeviceId == null || requestingDeviceName == null) {
        return Response.badRequest(
            body: jsonEncode({'error': 'Missing device info'}));
      }
      // Emit pairing request for the UI to handle
      _pairingRequestController.add({
        'deviceId': requestingDeviceId,
        'deviceName': requestingDeviceName,
      });
      return Response.ok(
          jsonEncode({'status': 'pending'}),
          headers: {'Content-Type': 'application/json'});
    } catch (e) {
      return Response.internalServerError(
          body: jsonEncode({'error': e.toString()}));
    }
  }

  final _pairingRequestController =
      StreamController<Map<String, String>>.broadcast();

  /// Stream of incoming pairing requests: {deviceId, deviceName}
  Stream<Map<String, String>> get pairingRequests =>
      _pairingRequestController.stream;

  // ── POST /sync/conflict-resolve ───────────────────────────

  Future<Response> _handleConflictResolve(Request req) async {
    try {
      final body =
          jsonDecode(await req.readAsString()) as Map<String, dynamic>;
      final entityType = body['entityType'] as String;
      final chosen = body['chosenVersion'] as String; // 'local' | 'remote'
      final data = body['data'] as Map<String, dynamic>?;

      if (chosen == 'remote' && data != null) {
        await _applyRemoteEntity(entityType, data);
      }

      return Response.ok(jsonEncode({'success': true}),
          headers: {'Content-Type': 'application/json'});
    } catch (e) {
      return Response.internalServerError(
          body: jsonEncode({'error': e.toString()}));
    }
  }

  // ── Merge helpers ─────────────────────────────────────────

  Future<_MergeResult> _mergeItem(Item remote) async {
    final local = _repo.itemById(remote.id);
    if (local == null) {
      // Check if we deleted it
      final deleted = _repo.allDeletedRecords
          .any((r) => r.entityType == 'item' && r.entityId == remote.id);
      if (!deleted) {
        remote.lastSyncedAt = DateTime.now();
        await _repo.saveItem(remote);
        return _MergeResult.accepted;
      }
      return _MergeResult.skipped;
    }

    final localUpdated = local.updatedAt;
    final remoteUpdated = remote.updatedAt;

    if (remoteUpdated.isAfter(localUpdated)) {
      // Remote wins — check for conflict
      final lastSync = local.lastSyncedAt;
      if (lastSync != null && localUpdated.isAfter(lastSync)) {
        // Both modified since last sync → conflict
        await _saveConflict('item', remote.id, remote.name,
            local.toJson(), remote.toJson(),
            localUpdated, remoteUpdated,
            remote.deviceOriginId ?? 'unknown', '');
        return _MergeResult.conflict;
      }
      remote.lastSyncedAt = DateTime.now();
      await _repo.saveItem(remote);
      return _MergeResult.accepted;
    }
    return _MergeResult.skipped; // local is newer or equal
  }

  Future<_MergeResult> _mergeRoom(Room remote) async {
    final local = _repo.roomById(remote.id);
    if (local == null) {
      final deleted = _repo.allDeletedRecords
          .any((r) => r.entityType == 'room' && r.entityId == remote.id);
      if (!deleted) {
        remote.lastSyncedAt = DateTime.now();
        await _repo.saveRoom(remote);
        return _MergeResult.accepted;
      }
      return _MergeResult.skipped;
    }
    final localUpdated = local.updatedAt ?? local.createdAt;
    final remoteUpdated = remote.updatedAt ?? remote.createdAt;
    if (remoteUpdated.isAfter(localUpdated)) {
      final lastSync = local.lastSyncedAt;
      if (lastSync != null && localUpdated.isAfter(lastSync)) {
        await _saveConflict('room', remote.id, remote.name,
            local.toJson(), remote.toJson(),
            localUpdated, remoteUpdated,
            remote.deviceOriginId ?? 'unknown', '');
        return _MergeResult.conflict;
      }
      remote.lastSyncedAt = DateTime.now();
      await _repo.saveRoom(remote);
      return _MergeResult.accepted;
    }
    return _MergeResult.skipped;
  }

  Future<_MergeResult> _mergeFloor(Floor remote) async {
    final local = _repo.floorById(remote.id);
    if (local == null) {
      final deleted = _repo.allDeletedRecords
          .any((r) => r.entityType == 'floor' && r.entityId == remote.id);
      if (!deleted) {
        remote.lastSyncedAt = DateTime.now();
        await _repo.saveFloor(remote);
        return _MergeResult.accepted;
      }
      return _MergeResult.skipped;
    }
    final localUpdated = local.updatedAt ?? local.createdAt;
    final remoteUpdated = remote.updatedAt ?? remote.createdAt;
    if (remoteUpdated.isAfter(localUpdated)) {
      final lastSync = local.lastSyncedAt;
      if (lastSync != null && localUpdated.isAfter(lastSync)) {
        await _saveConflict('floor', remote.id, remote.name,
            local.toJson(), remote.toJson(),
            localUpdated, remoteUpdated,
            remote.deviceOriginId ?? 'unknown', '');
        return _MergeResult.conflict;
      }
      remote.lastSyncedAt = DateTime.now();
      await _repo.saveFloor(remote);
      return _MergeResult.accepted;
    }
    return _MergeResult.skipped;
  }

  Future<_MergeResult> _mergeUser(User remote) async {
    final local = _repo.userById(remote.id);
    if (local == null) {
      remote.lastSyncedAt = DateTime.now();
      await _repo.saveUser(remote);
      return _MergeResult.accepted;
    }
    final localUpdated = local.updatedAt ?? local.createdAt;
    final remoteUpdated = remote.updatedAt ?? remote.createdAt;
    if (remoteUpdated.isAfter(localUpdated)) {
      final lastSync = local.lastSyncedAt;
      if (lastSync != null && localUpdated.isAfter(lastSync)) {
        await _saveConflict('user', remote.id, remote.name,
            local.toJson(), remote.toJson(),
            localUpdated, remoteUpdated,
            remote.deviceOriginId ?? 'unknown', '');
        return _MergeResult.conflict;
      }
      remote.lastSyncedAt = DateTime.now();
      await _repo.saveUser(remote);
      return _MergeResult.accepted;
    }
    return _MergeResult.skipped;
  }

  Future<void> _applyRemoteDeletion(
      String entityType, String entityId) async {
    switch (entityType) {
      case 'item':
        if (_repo.itemById(entityId) != null) {
          await _repo.deleteItem(entityId);
        }
        break;
      case 'room':
        if (_repo.roomById(entityId) != null) {
          await _repo.deleteRoom(entityId);
        }
        break;
      case 'floor':
        if (_repo.floorById(entityId) != null) {
          await _repo.deleteFloor(entityId);
        }
        break;
      case 'user':
        if (_repo.userById(entityId) != null) {
          await _repo.deleteUser(entityId);
        }
        break;
    }
  }

  Future<void> _applyRemoteEntity(
      String entityType, Map<String, dynamic> data) async {
    switch (entityType) {
      case 'item':
        await _repo.saveItem(Item.fromJson(data));
        break;
      case 'room':
        await _repo.saveRoom(Room.fromJson(data));
        break;
      case 'floor':
        await _repo.saveFloor(Floor.fromJson(data));
        break;
      case 'user':
        await _repo.saveUser(User.fromJson(data));
        break;
    }
  }

  Future<void> _saveConflict(
    String entityType,
    String entityId,
    String entityName,
    Map<String, dynamic> localJson,
    Map<String, dynamic> remoteJson,
    DateTime localUpdatedAt,
    DateTime remoteUpdatedAt,
    String remoteDeviceId,
    String remoteDeviceName,
  ) async {
    // Avoid duplicate conflicts for same entity
    final existing = _repo.pendingConflicts
        .any((c) => c.entityId == entityId && c.entityType == entityType);
    if (existing) return;

    // Try to look up device name
    final peerName = _repo.deviceById(remoteDeviceId)?.deviceName ??
        (remoteDeviceName.isNotEmpty ? remoteDeviceName : remoteDeviceId);

    final conflict = SyncConflict(
      id: '${entityType}_${entityId}_${DateTime.now().millisecondsSinceEpoch}',
      entityType: entityType,
      entityId: entityId,
      entityName: entityName,
      localVersion: localJson,
      remoteVersion: remoteJson,
      localUpdatedAt: localUpdatedAt,
      remoteUpdatedAt: remoteUpdatedAt,
      remoteDeviceId: remoteDeviceId,
      remoteDeviceName: peerName,
      detectedAt: DateTime.now(),
    );
    await _repo.addConflict(conflict);
  }
}

enum _MergeResult { accepted, skipped, conflict }
