import 'package:hive/hive.dart';

part 'room.g.dart';

@HiveType(typeId: 2)
class Room extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String floorId;

  @HiveField(2)
  String name;

  @HiveField(3)
  DateTime createdAt;

  Room({
    required this.id,
    required this.floorId,
    required this.name,
    required this.createdAt,
  });
}
