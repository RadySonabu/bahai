import 'package:hive/hive.dart';

part 'item.g.dart';

@HiveType(typeId: 3)
class Item extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String roomId;

  @HiveField(2)
  String name;

  @HiveField(3)
  List<String> tags;

  @HiveField(4)
  String? photoPath;

  @HiveField(5)
  DateTime createdAt;

  @HiveField(6)
  DateTime updatedAt;

  Item({
    required this.id,
    required this.roomId,
    required this.name,
    required this.tags,
    this.photoPath,
    required this.createdAt,
    required this.updatedAt,
  });
}
