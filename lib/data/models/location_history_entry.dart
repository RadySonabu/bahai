import 'dart:convert';

/// How this location entry was created.
enum LocationSource { autoEdit, manualReport, creation }

/// A single snapshot of where an item was seen / moved.
///
/// Stored as JSON in [AppConstants.locationHistoryBox] keyed by [id].
class LocationHistoryEntry {
  final String id;
  final String itemId;

  /// Denormalised floor/room data so the timeline reads correctly even if
  /// the room is later renamed.
  final String floorId;
  final String floorName;
  final String roomId;
  final String roomName;

  final String? movedByUserId;
  final String? movedByUserName;
  final LocationSource source;
  final DateTime timestamp;

  const LocationHistoryEntry({
    required this.id,
    required this.itemId,
    required this.floorId,
    required this.floorName,
    required this.roomId,
    required this.roomName,
    this.movedByUserId,
    this.movedByUserName,
    required this.source,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'itemId': itemId,
        'floorId': floorId,
        'floorName': floorName,
        'roomId': roomId,
        'roomName': roomName,
        'movedByUserId': movedByUserId,
        'movedByUserName': movedByUserName,
        'source': source.name,
        'timestamp': timestamp.toIso8601String(),
      };

  static LocationHistoryEntry fromJson(Map<String, dynamic> j) =>
      LocationHistoryEntry(
        id: j['id'] as String,
        itemId: j['itemId'] as String,
        floorId: j['floorId'] as String,
        floorName: j['floorName'] as String,
        roomId: j['roomId'] as String,
        roomName: j['roomName'] as String,
        movedByUserId: j['movedByUserId'] as String?,
        movedByUserName: j['movedByUserName'] as String?,
        source: LocationSource.values.firstWhere(
          (s) => s.name == j['source'],
          orElse: () => LocationSource.autoEdit,
        ),
        timestamp: DateTime.parse(j['timestamp'] as String),
      );

  static LocationHistoryEntry fromJsonString(String raw) =>
      fromJson(jsonDecode(raw) as Map<String, dynamic>);

  String toJsonString() => jsonEncode(toJson());

  /// Human-readable badge label for the source.
  String get sourceBadge {
    switch (source) {
      case LocationSource.creation:
        return 'Created';
      case LocationSource.autoEdit:
        return 'Edited';
      case LocationSource.manualReport:
        return 'Reported';
    }
  }
}
