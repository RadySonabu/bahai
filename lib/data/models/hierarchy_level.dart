import 'package:hive/hive.dart';

part 'hierarchy_level.g.dart';

@HiveType(typeId: 0)
class HierarchyLevel extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  int order;

  @HiveField(3)
  bool isActive;

  @HiveField(4)
  bool isLocked;

  HierarchyLevel({
    required this.id,
    required this.name,
    required this.order,
    required this.isActive,
    this.isLocked = false,
  });
}
