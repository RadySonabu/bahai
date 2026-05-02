import 'dart:convert';

enum ChoreRecurrence { daily, weekly, biweekly, monthly }
enum ChoreAssignmentMode { fairRotation, fixed, manual }

class ChoreDefinition {
  final String id;
  String name;
  String? description;
  String? floorId;
  String? roomId;
  ChoreRecurrence recurrenceType;
  int recurrenceInterval; // multiplier (usually 1)
  int pointValue;         // points earned on completion (1-10)
  ChoreAssignmentMode assignmentMode;
  String? fixedAssigneeId;
  List<String> eligibleUserIds;
  List<String> rotationQueue; // ordered queue of userIds for fair rotation
  String? currentAssigneeId;
  DateTime? lastCompletedAt;
  DateTime nextDueAt;
  final String createdByUserId;
  final DateTime createdAt;
  DateTime updatedAt;

  ChoreDefinition({
    required this.id,
    required this.name,
    this.description,
    this.floorId,
    this.roomId,
    required this.recurrenceType,
    this.recurrenceInterval = 1,
    this.pointValue = 1,
    required this.assignmentMode,
    this.fixedAssigneeId,
    required this.eligibleUserIds,
    required this.rotationQueue,
    this.currentAssigneeId,
    this.lastCompletedAt,
    required this.nextDueAt,
    required this.createdByUserId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isOverdue => nextDueAt.isBefore(DateTime.now());

  bool get isDueToday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueAt.year, nextDueAt.month, nextDueAt.day);
    return due.isAtSameMomentAs(today);
  }

  /// Compute the next due date after a completion at [from].
  static DateTime computeNextDueAt(DateTime from, ChoreRecurrence recurrence) {
    switch (recurrence) {
      case ChoreRecurrence.daily:
        return from.add(const Duration(days: 1));
      case ChoreRecurrence.weekly:
        return from.add(const Duration(days: 7));
      case ChoreRecurrence.biweekly:
        return from.add(const Duration(days: 14));
      case ChoreRecurrence.monthly:
        final month = from.month + 1;
        final year = from.year + (month > 12 ? 1 : 0);
        return DateTime(year, month > 12 ? month - 12 : month, from.day);
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'floorId': floorId,
        'roomId': roomId,
        'recurrenceType': recurrenceType.name,
        'recurrenceInterval': recurrenceInterval,
        'pointValue': pointValue,
        'assignmentMode': assignmentMode.name,
        'fixedAssigneeId': fixedAssigneeId,
        'eligibleUserIds': eligibleUserIds,
        'rotationQueue': rotationQueue,
        'currentAssigneeId': currentAssigneeId,
        'lastCompletedAt': lastCompletedAt?.toIso8601String(),
        'nextDueAt': nextDueAt.toIso8601String(),
        'createdByUserId': createdByUserId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  static ChoreDefinition fromJson(Map<String, dynamic> j) => ChoreDefinition(
        id: j['id'] as String,
        name: j['name'] as String,
        description: j['description'] as String?,
        floorId: j['floorId'] as String?,
        roomId: j['roomId'] as String?,
        recurrenceType: ChoreRecurrence.values.firstWhere(
            (e) => e.name == j['recurrenceType'],
            orElse: () => ChoreRecurrence.weekly),
        recurrenceInterval: (j['recurrenceInterval'] as int?) ?? 1,
        pointValue: (j['pointValue'] as int?) ?? 1,
        assignmentMode: ChoreAssignmentMode.values.firstWhere(
            (e) => e.name == j['assignmentMode'],
            orElse: () => ChoreAssignmentMode.fairRotation),
        fixedAssigneeId: j['fixedAssigneeId'] as String?,
        eligibleUserIds:
            (j['eligibleUserIds'] as List?)?.cast<String>() ?? [],
        rotationQueue:
            (j['rotationQueue'] as List?)?.cast<String>() ?? [],
        currentAssigneeId: j['currentAssigneeId'] as String?,
        lastCompletedAt: j['lastCompletedAt'] != null
            ? DateTime.parse(j['lastCompletedAt'] as String)
            : null,
        nextDueAt: DateTime.parse(j['nextDueAt'] as String),
        createdByUserId: j['createdByUserId'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );

  String toJsonString() => jsonEncode(toJson());
  static ChoreDefinition fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);
}
