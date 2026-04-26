import 'package:hive/hive.dart';

part 'home_task.g.dart';

enum HomeTaskStatus { todo, inProgress, done, cancelled }

enum HomeTaskPriority { low, normal, high }

@HiveType(typeId: 10)
class HomeTask extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String title;

  @HiveField(2, defaultValue: null)
  String? description;

  @HiveField(3, defaultValue: null)
  DateTime? dueDate;

  /// null = unassigned
  @HiveField(4, defaultValue: null)
  String? assignedUserId;

  /// HomeTaskStatus.index
  @HiveField(5)
  late int statusIndex;

  @HiveField(6)
  late DateTime createdAt;

  @HiveField(7, defaultValue: null)
  String? createdByUserId;

  /// HomeTaskPriority.index — defaults to normal (1)
  @HiveField(8, defaultValue: 1)
  late int priorityIndex;

  @HiveField(9, defaultValue: null)
  DateTime? completedAt;

  HomeTaskStatus get status => HomeTaskStatus.values[statusIndex];
  set status(HomeTaskStatus s) => statusIndex = s.index;

  HomeTaskPriority get priority => HomeTaskPriority.values[priorityIndex];
  set priority(HomeTaskPriority p) => priorityIndex = p.index;

  bool get isDone => status == HomeTaskStatus.done;
  bool get isActive =>
      status == HomeTaskStatus.todo || status == HomeTaskStatus.inProgress;

  bool get isOverdue {
    if (dueDate == null || isDone) return false;
    return dueDate!.isBefore(DateTime.now());
  }
}
