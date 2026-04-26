import 'dart:convert';

/// A pending conflict between local and remote versions of the same entity.
class SyncConflict {
  final String id; // unique conflict ID
  final String entityType; // 'item' | 'room' | 'floor' | 'user'
  final String entityId;
  final String entityName; // human-readable label
  final Map<String, dynamic> localVersion;
  final Map<String, dynamic> remoteVersion;
  final DateTime localUpdatedAt;
  final DateTime remoteUpdatedAt;
  final String remoteDeviceId;
  final String remoteDeviceName;
  final DateTime detectedAt;

  const SyncConflict({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.entityName,
    required this.localVersion,
    required this.remoteVersion,
    required this.localUpdatedAt,
    required this.remoteUpdatedAt,
    required this.remoteDeviceId,
    required this.remoteDeviceName,
    required this.detectedAt,
  });

  /// Returns a map of fields that differ between local and remote.
  Map<String, ({dynamic local, dynamic remote})> get diffedFields {
    final result = <String, ({dynamic local, dynamic remote})>{};
    final allKeys = {
      ...localVersion.keys,
      ...remoteVersion.keys,
    }.where((k) => !_ignoredKeys.contains(k));
    for (final key in allKeys) {
      final l = localVersion[key];
      final r = remoteVersion[key];
      if (l.toString() != r.toString()) {
        result[key] = (local: l, remote: r);
      }
    }
    return result;
  }

  static const _ignoredKeys = {
    'lastSyncedAt',
    'deviceOriginId',
    'updatedAt',
    'createdAt',
  };

  Map<String, dynamic> toJson() => {
        'id': id,
        'entityType': entityType,
        'entityId': entityId,
        'entityName': entityName,
        'localVersion': localVersion,
        'remoteVersion': remoteVersion,
        'localUpdatedAt': localUpdatedAt.toIso8601String(),
        'remoteUpdatedAt': remoteUpdatedAt.toIso8601String(),
        'remoteDeviceId': remoteDeviceId,
        'remoteDeviceName': remoteDeviceName,
        'detectedAt': detectedAt.toIso8601String(),
      };

  static SyncConflict fromJson(Map<String, dynamic> j) => SyncConflict(
        id: j['id'] as String,
        entityType: j['entityType'] as String,
        entityId: j['entityId'] as String,
        entityName: j['entityName'] as String,
        localVersion: j['localVersion'] as Map<String, dynamic>,
        remoteVersion: j['remoteVersion'] as Map<String, dynamic>,
        localUpdatedAt: DateTime.parse(j['localUpdatedAt'] as String),
        remoteUpdatedAt: DateTime.parse(j['remoteUpdatedAt'] as String),
        remoteDeviceId: j['remoteDeviceId'] as String,
        remoteDeviceName: j['remoteDeviceName'] as String,
        detectedAt: DateTime.parse(j['detectedAt'] as String),
      );

  String toJsonString() => jsonEncode(toJson());
  static SyncConflict fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);
}
