import 'dart:convert';

class ChoreCompletion {
  final String id;
  final String choreId;
  final String completedByUserId;
  final String completedByUserName;
  final DateTime completedAt;
  final int pointsEarned;
  final bool wasOnTime;

  ChoreCompletion({
    required this.id,
    required this.choreId,
    required this.completedByUserId,
    required this.completedByUserName,
    required this.completedAt,
    required this.pointsEarned,
    required this.wasOnTime,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'choreId': choreId,
        'completedByUserId': completedByUserId,
        'completedByUserName': completedByUserName,
        'completedAt': completedAt.toIso8601String(),
        'pointsEarned': pointsEarned,
        'wasOnTime': wasOnTime,
      };

  static ChoreCompletion fromJson(Map<String, dynamic> j) => ChoreCompletion(
        id: j['id'] as String,
        choreId: j['choreId'] as String,
        completedByUserId: j['completedByUserId'] as String,
        completedByUserName: j['completedByUserName'] as String,
        completedAt: DateTime.parse(j['completedAt'] as String),
        pointsEarned: j['pointsEarned'] as int,
        wasOnTime: j['wasOnTime'] as bool,
      );

  String toJsonString() => jsonEncode(toJson());
  static ChoreCompletion fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);
}
