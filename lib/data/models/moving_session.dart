import 'package:hive/hive.dart';
part 'moving_session.g.dart';

@HiveType(typeId: 8)
class MovingSession extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2, defaultValue: true)
  bool isActive;

  @HiveField(3)
  DateTime createdAt;

  @HiveField(4)
  DateTime? completedAt;

  MovingSession({
    required this.id,
    required this.name,
    this.isActive = true,
    required this.createdAt,
    this.completedAt,
  });
}
