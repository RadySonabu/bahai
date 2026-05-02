import 'dart:convert';
import 'deleted_record.dart';

/// Lightweight record included in the manifest for comparison.
class ManifestEntry {
  final String id;
  final DateTime updatedAt;
  const ManifestEntry({required this.id, required this.updatedAt});

  Map<String, dynamic> toJson() =>
      {'id': id, 'updatedAt': updatedAt.toIso8601String()};

  static ManifestEntry fromJson(Map<String, dynamic> j) => ManifestEntry(
        id: j['id'] as String,
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );
}

/// Manifest of one device's current data state, used for diff calculation.
class SyncManifest {
  final String deviceId;
  final DateTime generatedAt;
  final List<ManifestEntry> items;
  final List<ManifestEntry> rooms;
  final List<ManifestEntry> floors;
  final List<ManifestEntry> users;
  final List<ManifestEntry> activityLogs; // { id, updatedAt=timestamp }
  final List<DeletedRecord> deletedRecords;

  const SyncManifest({
    required this.deviceId,
    required this.generatedAt,
    required this.items,
    required this.rooms,
    required this.floors,
    required this.users,
    required this.activityLogs,
    required this.deletedRecords,
  });

  Map<String, dynamic> toJson() => {
        'deviceId': deviceId,
        'generatedAt': generatedAt.toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
        'rooms': rooms.map((e) => e.toJson()).toList(),
        'floors': floors.map((e) => e.toJson()).toList(),
        'users': users.map((e) => e.toJson()).toList(),
        'activityLogs': activityLogs.map((e) => e.toJson()).toList(),
        'deletedRecords': deletedRecords.map((e) => e.toJson()).toList(),
      };

  static SyncManifest fromJson(Map<String, dynamic> j) {
    List<ManifestEntry> entries(String key) =>
        (j[key] as List? ?? [])
            .map((e) => ManifestEntry.fromJson(e as Map<String, dynamic>))
            .toList();
    return SyncManifest(
      deviceId: j['deviceId'] as String,
      generatedAt: DateTime.parse(j['generatedAt'] as String),
      items: entries('items'),
      rooms: entries('rooms'),
      floors: entries('floors'),
      users: entries('users'),
      activityLogs: entries('activityLogs'),
      deletedRecords: (j['deletedRecords'] as List? ?? [])
          .map((e) => DeletedRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  String toJsonString() => jsonEncode(toJson());
  static SyncManifest fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);
}
