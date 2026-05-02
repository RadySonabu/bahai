import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_constants.dart';
import '../models/item.dart';
import '../models/room.dart';
import '../models/floor.dart';
import '../models/user.dart';
import '../models/activity_log.dart';
import '../models/sync/deleted_record.dart';
import '../models/sync/sync_conflict.dart';
import '../models/sync/device_info.dart';
import '../models/sync/sync_manifest.dart';

const _uuid = Uuid();

/// Provides unified data access for the LAN sync layer.
/// Reads/writes directly to Hive boxes — safe to use outside Riverpod.
class SyncRepository {
  SyncRepository._();
  static final SyncRepository instance = SyncRepository._();

  // ── Settings box helpers ─────────────────────────────────

  Box get _settings => Hive.box(AppConstants.settingsBox);

  String get deviceId {
    var id = _settings.get(AppConstants.deviceIdKey) as String?;
    if (id == null) {
      id = _uuid.v4();
      _settings.put(AppConstants.deviceIdKey, id);
    }
    return id;
  }

  String get deviceName =>
      _settings.get(AppConstants.deviceNameKey, defaultValue: 'HomeStock Device')
          as String;
  set deviceName(String v) => _settings.put(AppConstants.deviceNameKey, v);

  String get householdToken {
    var token = _settings.get(AppConstants.householdTokenKey) as String?;
    if (token == null) {
      token = _uuid.v4();
      _settings.put(AppConstants.householdTokenKey, token);
    }
    return token;
  }
  set householdToken(String v) =>
      _settings.put(AppConstants.householdTokenKey, v);

  bool get hasHouseholdToken =>
      _settings.get(AppConstants.householdTokenKey) != null;

  bool get syncEnabled =>
      _settings.get(AppConstants.syncEnabledKey, defaultValue: true) as bool;
  set syncEnabled(bool v) => _settings.put(AppConstants.syncEnabledKey, v);

  int get syncIntervalMinutes =>
      _settings.get(AppConstants.syncIntervalKey,
          defaultValue: AppConstants.defaultSyncIntervalMinutes) as int;
  set syncIntervalMinutes(int v) =>
      _settings.put(AppConstants.syncIntervalKey, v);

  int get serverPort =>
      _settings.get(AppConstants.serverPortKey,
          defaultValue: AppConstants.defaultSyncPort) as int;
  set serverPort(int v) => _settings.put(AppConstants.serverPortKey, v);

  DateTime? get lastSyncAt {
    final s = _settings.get(AppConstants.lastSyncAtKey) as String?;
    return s != null ? DateTime.parse(s) : null;
  }
  set lastSyncAt(DateTime? v) =>
      _settings.put(AppConstants.lastSyncAtKey, v?.toIso8601String());

  DateTime? lastSyncWithPeer(String peerId) {
    final s = _settings.get('sync_peer_$peerId') as String?;
    return s != null ? DateTime.parse(s) : null;
  }
  void setLastSyncWithPeer(String peerId, DateTime t) =>
      _settings.put('sync_peer_$peerId', t.toIso8601String());

  // ── Entity boxes ─────────────────────────────────────────

  List<Item> get allItems =>
      Hive.box<Item>(AppConstants.itemsBox).values.toList();
  List<Room> get allRooms =>
      Hive.box<Room>(AppConstants.roomsBox).values.toList();
  List<Floor> get allFloors =>
      Hive.box<Floor>(AppConstants.floorsBox).values.toList();
  List<User> get allUsers =>
      Hive.box<User>(AppConstants.usersBox).values.toList();
  List<ActivityLog> get allLogs =>
      Hive.box<ActivityLog>(AppConstants.activityLogBox).values.toList();

  Item? itemById(String id) =>
      Hive.box<Item>(AppConstants.itemsBox).values
          .firstWhereOrNull((e) => e.id == id);
  Room? roomById(String id) =>
      Hive.box<Room>(AppConstants.roomsBox).values
          .firstWhereOrNull((e) => e.id == id);
  Floor? floorById(String id) =>
      Hive.box<Floor>(AppConstants.floorsBox).values
          .firstWhereOrNull((e) => e.id == id);
  User? userById(String id) =>
      Hive.box<User>(AppConstants.usersBox).values
          .firstWhereOrNull((e) => e.id == id);
  ActivityLog? logById(String id) =>
      Hive.box<ActivityLog>(AppConstants.activityLogBox).values
          .firstWhereOrNull((e) => e.id == id);

  Future<void> saveItem(Item item) async =>
      Hive.box<Item>(AppConstants.itemsBox).put(item.id, item);
  Future<void> saveRoom(Room room) async =>
      Hive.box<Room>(AppConstants.roomsBox).put(room.id, room);
  Future<void> saveFloor(Floor floor) async =>
      Hive.box<Floor>(AppConstants.floorsBox).put(floor.id, floor);
  Future<void> saveUser(User user) async =>
      Hive.box<User>(AppConstants.usersBox).put(user.id, user);
  Future<void> saveLog(ActivityLog log) async =>
      Hive.box<ActivityLog>(AppConstants.activityLogBox).put(log.id, log);

  Future<void> deleteItem(String id) async =>
      Hive.box<Item>(AppConstants.itemsBox).delete(id);
  Future<void> deleteRoom(String id) async =>
      Hive.box<Room>(AppConstants.roomsBox).delete(id);
  Future<void> deleteFloor(String id) async =>
      Hive.box<Floor>(AppConstants.floorsBox).delete(id);
  Future<void> deleteUser(String id) async =>
      Hive.box<User>(AppConstants.usersBox).delete(id);

  // ── Deleted Records ──────────────────────────────────────

  Box<String> get _deletedBox =>
      Hive.box<String>(AppConstants.deletedRecordsBox);

  List<DeletedRecord> get allDeletedRecords => _deletedBox.values
      .map((s) => DeletedRecord.fromJsonString(s))
      .toList();

  Future<void> recordDeletion(String entityType, String entityId) async {
    final rec = DeletedRecord(
      id: _uuid.v4(),
      entityType: entityType,
      entityId: entityId,
      deletedAt: DateTime.now(),
      deviceId: deviceId,
    );
    await _deletedBox.put(rec.id, rec.toJsonString());
    await _pruneOldDeletedRecords();
  }

  Future<void> _pruneOldDeletedRecords() async {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    final toDelete = _deletedBox.toMap().entries
        .where((e) {
          final rec = DeletedRecord.fromJsonString(e.value);
          return rec.deletedAt.isBefore(cutoff);
        })
        .map((e) => e.key)
        .toList();
    for (final k in toDelete) {
      await _deletedBox.delete(k);
    }
  }

  // ── Known Devices ────────────────────────────────────────

  Box<String> get _devicesBox =>
      Hive.box<String>(AppConstants.knownDevicesBox);

  List<DeviceInfo> get knownDevices => _devicesBox.values
      .map((s) => DeviceInfo.fromJsonString(s))
      .toList();

  DeviceInfo? deviceById(String id) {
    final s = _devicesBox.get(id);
    return s != null ? DeviceInfo.fromJsonString(s) : null;
  }

  Future<void> upsertDevice(DeviceInfo d) async =>
      _devicesBox.put(d.deviceId, d.toJsonString());

  Future<void> forgetDevice(String deviceId) async =>
      _devicesBox.delete(deviceId);

  Future<void> clearAllDevices() async => _devicesBox.clear();

  // ── Pending Conflicts ────────────────────────────────────

  Box<String> get _conflictsBox =>
      Hive.box<String>(AppConstants.pendingConflictsBox);

  List<SyncConflict> get pendingConflicts => _conflictsBox.values
      .map((s) => SyncConflict.fromJsonString(s))
      .toList();

  int get pendingConflictCount => _conflictsBox.length;

  Future<void> addConflict(SyncConflict c) async =>
      _conflictsBox.put(c.id, c.toJsonString());

  Future<void> removeConflict(String conflictId) async =>
      _conflictsBox.delete(conflictId);

  Future<void> clearAllConflicts() async => _conflictsBox.clear();

  // ── Manifest generation ──────────────────────────────────

  SyncManifest buildManifest() {
    DateTime effDate(DateTime? upd, DateTime created) => upd ?? created;

    return SyncManifest(
      deviceId: deviceId,
      generatedAt: DateTime.now(),
      items: allItems.map((e) => ManifestEntry(
            id: e.id,
            updatedAt: e.updatedAt,
          )).toList(),
      rooms: allRooms.map((e) => ManifestEntry(
            id: e.id,
            updatedAt: effDate(e.updatedAt, e.createdAt),
          )).toList(),
      floors: allFloors.map((e) => ManifestEntry(
            id: e.id,
            updatedAt: effDate(e.updatedAt, e.createdAt),
          )).toList(),
      users: allUsers.map((e) => ManifestEntry(
            id: e.id,
            updatedAt: effDate(e.updatedAt, e.createdAt),
          )).toList(),
      activityLogs: allLogs.map((e) => ManifestEntry(
            id: e.id,
            updatedAt: e.timestamp,
          )).toList(),
      deletedRecords: allDeletedRecords,
    );
  }

  // ── Reset ────────────────────────────────────────────────

  Future<void> resetSyncData() async {
    await _devicesBox.clear();
    await _deletedBox.clear();
    await _conflictsBox.clear();
    lastSyncAt = null;
    // Clear per-peer sync timestamps
    final toDelete = _settings.keys
        .where((k) => k.toString().startsWith('sync_peer_'))
        .toList();
    for (final k in toDelete) {
      await _settings.delete(k);
    }
  }
}

extension _IterableX<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final e in this) {
      if (test(e)) return e;
    }
    return null;
  }
}
