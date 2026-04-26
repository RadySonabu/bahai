import 'package:hive/hive.dart';
import '../models/home_task.dart';
import '../../core/constants/app_constants.dart';

class HomeTaskRepository {
  Box<HomeTask> get _box => Hive.box<HomeTask>(AppConstants.homeTaskBox);

  List<HomeTask> getAll() {
    final tasks = _box.values.toList();
    tasks.sort((a, b) {
      // Sort by: overdue first, then by priority desc, then by createdAt desc
      if (a.isOverdue != b.isOverdue) return a.isOverdue ? -1 : 1;
      if (a.priorityIndex != b.priorityIndex) {
        return b.priorityIndex.compareTo(a.priorityIndex);
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return tasks;
  }

  Future<void> save(HomeTask task) async => _box.put(task.id, task);

  Future<void> delete(String id) async => _box.delete(id);
}
