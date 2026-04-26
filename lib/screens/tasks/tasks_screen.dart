import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/home_task.dart';
import '../../data/models/user.dart';
import '../../providers/home_task_provider.dart';
import '../../providers/user_provider.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(homeTaskProvider);
    final usersAsync = ref.watch(usersProvider);
    final users = usersAsync.valueOrNull ?? [];

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Home Tasks'),
        bottom: TabBar(
          controller: _tab,
          labelStyle:
              const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          unselectedLabelStyle: const TextStyle(fontSize: 13),
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'To Do'),
            Tab(text: 'In Progress'),
            Tab(text: 'Done'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditSheet(context, users: users),
        backgroundColor: AppTheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: tasksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (tasks) => TabBarView(
          controller: _tab,
          children: [
            _TaskList(
              tasks: tasks,
              users: users,
              onEdit: (t) => _showAddEditSheet(context, task: t, users: users),
            ),
            _TaskList(
              tasks: tasks.where((t) => t.status == HomeTaskStatus.todo).toList(),
              users: users,
              emptyLabel: 'No tasks to do',
              onEdit: (t) => _showAddEditSheet(context, task: t, users: users),
            ),
            _TaskList(
              tasks: tasks
                  .where((t) => t.status == HomeTaskStatus.inProgress)
                  .toList(),
              users: users,
              emptyLabel: 'Nothing in progress',
              onEdit: (t) => _showAddEditSheet(context, task: t, users: users),
            ),
            _TaskList(
              tasks: tasks.where((t) => t.status == HomeTaskStatus.done).toList(),
              users: users,
              emptyLabel: 'No completed tasks',
              onEdit: (t) => _showAddEditSheet(context, task: t, users: users),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddEditSheet(
    BuildContext context, {
    HomeTask? task,
    required List<User> users,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AddEditTaskSheet(task: task, users: users),
    );
  }
}

// ── Task List ──────────────────────────────────────────────────────────────

class _TaskList extends ConsumerWidget {
  final List<HomeTask> tasks;
  final List<User> users;
  final String? emptyLabel;
  final void Function(HomeTask) onEdit;

  const _TaskList({
    required this.tasks,
    required this.users,
    this.emptyLabel,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.task_alt, size: 60, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              emptyLabel ?? 'No tasks yet',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: tasks.length,
      separatorBuilder: (_, i) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _TaskCard(
        task: tasks[i],
        users: users,
        onEdit: () => onEdit(tasks[i]),
      ),
    );
  }
}

// ── Task Card ──────────────────────────────────────────────────────────────

class _TaskCard extends ConsumerWidget {
  final HomeTask task;
  final List<User> users;
  final VoidCallback onEdit;

  const _TaskCard({
    required this.task,
    required this.users,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignee = task.assignedUserId != null
        ? users.where((u) => u.id == task.assignedUserId).firstOrNull
        : null;

    return Dismissible(
      key: ValueKey(task.id),
      direction: task.isDone
          ? DismissDirection.endToStart
          : DismissDirection.horizontal,
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          // Mark done
          await ref
              .read(homeTaskProvider.notifier)
              .setStatus(task, HomeTaskStatus.done);
          return false; // don't remove card, just update
        } else {
          // Delete
          return await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Delete task?'),
              content: Text('"${task.title}" will be removed permanently.'),
              actions: [
                TextButton(
                    onPressed: () => dialogContext.pop(false),
                    child: const Text('Cancel')),
                TextButton(
                    onPressed: () => dialogContext.pop(true),
                    child: const Text('Delete',
                        style: TextStyle(color: Colors.red))),
              ],
            ),
          );
        }
      },
      onDismissed: (_) =>
          ref.read(homeTaskProvider.notifier).deleteTask(task.id),
      background: Container(
        decoration: BoxDecoration(
          color: Colors.green[50],
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        child: const Icon(Icons.check_circle_outline, color: Colors.green),
      ),
      secondaryBackground: Container(
        decoration: BoxDecoration(
          color: Colors.red[50],
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: Colors.red),
      ),
      child: GestureDetector(
        onTap: onEdit,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 8,
                  offset: Offset(0, 2))
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Priority stripe
              Container(
                width: 4,
                height: 48,
                decoration: BoxDecoration(
                  color: _priorityColor(task.priority),
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            task.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: task.isDone
                                  ? AppTheme.textSecondary
                                  : AppTheme.textPrimary,
                              decoration: task.isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                        _StatusChip(status: task.status),
                      ],
                    ),
                    if (task.description != null &&
                        task.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        task.description!,
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        // Assignee
                        if (assignee != null) ...[
                          CircleAvatar(
                            radius: 10,
                            backgroundColor:
                                AppTheme.primary.withValues(alpha: 0.15),
                            child: Text(
                              assignee.name.isNotEmpty
                                  ? assignee.name[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primary),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            assignee.name,
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.textSecondary),
                          ),
                        ] else ...[
                          const Icon(Icons.person_outline,
                              size: 14, color: AppTheme.textSecondary),
                          const SizedBox(width: 4),
                          const Text(
                            'Unassigned',
                            style: TextStyle(
                                fontSize: 12, color: AppTheme.textSecondary),
                          ),
                        ],
                        const Spacer(),
                        // Due date
                        if (task.dueDate != null)
                          _DueDateChip(dueDate: task.dueDate!, done: task.isDone),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _priorityColor(HomeTaskPriority p) {
    switch (p) {
      case HomeTaskPriority.low:
        return Colors.grey[300]!;
      case HomeTaskPriority.normal:
        return AppTheme.primary.withValues(alpha: 0.6);
      case HomeTaskPriority.high:
        return Colors.orange;
    }
  }
}

// ── Status Chip ────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  final HomeTaskStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      HomeTaskStatus.todo => ('To Do', const Color(0xFFF0F0F0), AppTheme.textSecondary),
      HomeTaskStatus.inProgress => ('In Progress', const Color(0xFFE8F4FF), const Color(0xFF0091EA)),
      HomeTaskStatus.done => ('Done', const Color(0xFFE8F8EF), AppTheme.primary),
      HomeTaskStatus.cancelled => ('Cancelled', const Color(0xFFFFEEEE), Colors.red),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(100)),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

// ── Due Date Chip ──────────────────────────────────────────────────────────

class _DueDateChip extends StatelessWidget {
  final DateTime dueDate;
  final bool done;
  const _DueDateChip({required this.dueDate, required this.done});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final d = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final t = DateTime(today.year, today.month, today.day);
    final diff = d.difference(t).inDays;

    final isOverdue = diff < 0 && !done;
    final isToday = diff == 0;
    final isSoon = diff > 0 && diff <= 2;

    final color = done
        ? AppTheme.textSecondary
        : isOverdue
            ? Colors.red
            : isToday || isSoon
                ? Colors.orange[700]!
                : AppTheme.textSecondary;

    final label = isOverdue
        ? '${-diff}d overdue'
        : isToday
            ? 'Due today'
            : DateFormat('MMM d').format(dueDate);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.calendar_today_outlined, size: 12, color: color),
        const SizedBox(width: 3),
        Text(label,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: color)),
      ],
    );
  }
}

// ── Add / Edit Sheet ───────────────────────────────────────────────────────

class _AddEditTaskSheet extends ConsumerStatefulWidget {
  final HomeTask? task;
  final List<User> users;

  const _AddEditTaskSheet({this.task, required this.users});

  @override
  ConsumerState<_AddEditTaskSheet> createState() => _AddEditTaskSheetState();
}

class _AddEditTaskSheetState extends ConsumerState<_AddEditTaskSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late HomeTaskPriority _priority;
  late HomeTaskStatus _status;
  String? _assignedUserId;
  DateTime? _dueDate;

  bool get _isEdit => widget.task != null;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _titleCtrl = TextEditingController(text: t?.title ?? '');
    _descCtrl = TextEditingController(text: t?.description ?? '');
    _priority = t?.priority ?? HomeTaskPriority.normal;
    _status = t?.status ?? HomeTaskStatus.todo;
    _assignedUserId = t?.assignedUserId;
    _dueDate = t?.dueDate;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isEdit ? 'Edit Task' : 'New Task',
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 16),

          // Title
          TextField(
            controller: _titleCtrl,
            autofocus: !_isEdit,
            decoration: const InputDecoration(
              hintText: 'Task title',
              labelText: 'Title',
            ),
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 12),

          // Description
          TextField(
            controller: _descCtrl,
            decoration: const InputDecoration(
              hintText: 'Optional description',
              labelText: 'Description',
            ),
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 16),

          // Priority
          const Text('Priority',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary)),
          const SizedBox(height: 8),
          Row(
            children: HomeTaskPriority.values.map((p) {
              final selected = _priority == p;
              final (label, color) = switch (p) {
                HomeTaskPriority.low => ('Low', Colors.grey),
                HomeTaskPriority.normal => ('Normal', AppTheme.primary),
                HomeTaskPriority.high => ('High', Colors.orange),
              };
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _priority = p),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: selected
                          ? color.withValues(alpha: 0.15)
                          : const Color(0xFFF0F0F0),
                      borderRadius: BorderRadius.circular(100),
                      border: selected
                          ? Border.all(color: color.withValues(alpha: 0.5))
                          : null,
                    ),
                    child: Text(label,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: selected ? color : AppTheme.textSecondary)),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Status (edit only)
          if (_isEdit) ...[
            const Text('Status',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: HomeTaskStatus.values.map((s) {
                  final selected = _status == s;
                  final (label, color) = switch (s) {
                    HomeTaskStatus.todo => ('To Do', AppTheme.textSecondary),
                    HomeTaskStatus.inProgress =>
                      ('In Progress', const Color(0xFF0091EA)),
                    HomeTaskStatus.done => ('Done', AppTheme.primary),
                    HomeTaskStatus.cancelled => ('Cancelled', Colors.red),
                  };
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() => _status = s),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: selected
                              ? color.withValues(alpha: 0.12)
                              : const Color(0xFFF0F0F0),
                          borderRadius: BorderRadius.circular(100),
                          border: selected
                              ? Border.all(color: color.withValues(alpha: 0.4))
                              : null,
                        ),
                        child: Text(label,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? color
                                    : AppTheme.textSecondary)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Assignee
          const Text('Assignee',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // None option
                _AssigneeChip(
                  label: 'None',
                  initials: '—',
                  selected: _assignedUserId == null,
                  onTap: () => setState(() => _assignedUserId = null),
                ),
                ...widget.users.map((u) => _AssigneeChip(
                      label: u.name,
                      initials: u.name.isNotEmpty
                          ? u.name[0].toUpperCase()
                          : '?',
                      selected: _assignedUserId == u.id,
                      onTap: () => setState(() => _assignedUserId = u.id),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Due date
          GestureDetector(
            onTap: _pickDueDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today_outlined,
                      size: 18,
                      color: _dueDate != null
                          ? AppTheme.primary
                          : AppTheme.textSecondary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _dueDate != null
                          ? 'Due ${DateFormat('MMM d, y').format(_dueDate!)}'
                          : 'No due date',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _dueDate != null
                              ? AppTheme.textPrimary
                              : AppTheme.textSecondary),
                    ),
                  ),
                  if (_dueDate != null)
                    GestureDetector(
                      onTap: () => setState(() => _dueDate = null),
                      child: const Icon(Icons.close,
                          size: 16, color: AppTheme.textSecondary),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Save
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              child: Text(_isEdit ? 'Save Changes' : 'Add Task',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    final notifier = ref.read(homeTaskProvider.notifier);
    if (_isEdit) {
      final t = widget.task!;
      t
        ..title = title
        ..description = _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim()
        ..dueDate = _dueDate
        ..assignedUserId = _assignedUserId
        ..priority = _priority
        ..status = _status
        ..completedAt =
            _status == HomeTaskStatus.done ? (t.completedAt ?? DateTime.now()) : null;
      await notifier.updateTask(
        id: t.id,
        title: title,
        description: t.description,
        dueDate: _dueDate,
        assignedUserId: _assignedUserId,
        priority: _priority,
        status: _status,
      );
    } else {
      await notifier.addTask(
        title: title,
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        dueDate: _dueDate,
        assignedUserId: _assignedUserId,
        priority: _priority,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }
}

class _AssigneeChip extends StatelessWidget {
  final String label;
  final String initials;
  final bool selected;
  final VoidCallback onTap;

  const _AssigneeChip({
    required this.label,
    required this.initials,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primary.withValues(alpha: 0.12)
              : const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(100),
          border: selected
              ? Border.all(color: AppTheme.primary.withValues(alpha: 0.4))
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (initials != '—')
              CircleAvatar(
                radius: 9,
                backgroundColor: selected
                    ? AppTheme.primary
                    : Colors.grey[400]!,
                child: Text(initials,
                    style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
              ),
            if (initials != '—') const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppTheme.primary : AppTheme.textSecondary)),
          ],
        ),
      ),
    );
  }
}
