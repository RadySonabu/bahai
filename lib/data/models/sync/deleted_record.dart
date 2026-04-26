import 'dart:convert';

/// Tracks a locally-deleted entity so peers can apply the same deletion.
class DeletedRecord {
  final String id; // unique ID for this deletion record
  final String entityType; // 'item' | 'room' | 'floor' | 'user' | ...
  final String entityId;   // ID of the deleted entity
  final DateTime deletedAt;
  final String deviceId;   // device that performed the deletion

  const DeletedRecord({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.deletedAt,
    required this.deviceId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'entityType': entityType,
        'entityId': entityId,
        'deletedAt': deletedAt.toIso8601String(),
        'deviceId': deviceId,
      };

  static DeletedRecord fromJson(Map<String, dynamic> j) => DeletedRecord(
        id: j['id'] as String,
        entityType: j['entityType'] as String,
        entityId: j['entityId'] as String,
        deletedAt: DateTime.parse(j['deletedAt'] as String),
        deviceId: j['deviceId'] as String,
      );

  String toJsonString() => jsonEncode(toJson());
  static DeletedRecord fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);
}
