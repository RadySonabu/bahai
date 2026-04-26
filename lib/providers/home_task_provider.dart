import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/home_task.dart';
import '../data/repositories/home_task_repository.dart';

final homeTaskProvider =
    AsyncNotifierProvider<HomeTaskNotifier, List<HomeTask>>(
  HomeTaskNotifier.new,
);

class HomeTaskNotifier extends AsyncNotifier<List<HomeTask>> {
  final _repo = HomeTaskRepository();

  @override
  Future<List<HomeTask>> build() async => _repo.getAll();

  Future<void> addTask({
    required String title,
    String? description,
    DateTime? dueDate,
    String? assignedUserId,
    String? createdByUserId,
    HomeTaskPriority priority = HomeTaskPriority.normal,
  }) async {
    final task = HomeTask()
      ..id = const Uuid().v4()
      ..title = title
      ..description = description
      ..dueDate = dueDate
      ..assignedUserId = assignedUserId
      ..statusIndex = HomeTaskStatus.todo.index
      ..priorityIndex = priority.index
      ..createdAt = DateTime.now()
      ..createdByUserId = createdByUserId;
    await _repo.save(task);
    ref.invalidateSelf();
  }

  Future<void> updateTask({
    required String id,
    String? title,
    String? description,
    DateTime? dueDate,
    String? assignedUserId,
    HomeTaskPriority? priority,
    HomeTaskStatus? status,
  }) async {
    final tasks = state.valueOrNull ?? [];
    final task = tasks.firstWhere((t) => t.id == id);
    if (title != null) task.title = title;
    if (description != null) task.description = description;
    if (dueDate != null) task.dueDate = dueDate;
    if (assignedUserId != null) task.assignedUserId = assignedUserId;
    if (priority != null) task.priority = priority;
    if (status != null) {
      task.status = status;
      task.completedAt =
          status == HomeTaskStatus.done ? DateTime.now() : null;
    }
    await _repo.save(task);
    ref.invalidateSelf();
  }

  Future<void> setStatus(HomeTask task, HomeTaskStatus status) async {
    task.status = status;
    task.completedAt =
        status == HomeTaskStatus.done ? DateTime.now() : null;
    await _repo.save(task);
    ref.invalidateSelf();
  }

  Future<void> deleteTask(String id) async {
    await _repo.delete(id);
    ref.invalidateSelf();
  }
}
