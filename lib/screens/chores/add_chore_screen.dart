import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/chore_definition.dart';
import '../../data/models/floor.dart';
import '../../data/models/room.dart';
import '../../data/models/user.dart';
import '../../providers/chore_provider.dart';
import '../../providers/floor_provider.dart';
import '../../providers/room_provider.dart';
import '../../providers/user_provider.dart';

class AddChoreScreen extends ConsumerStatefulWidget {
  const AddChoreScreen({super.key});

  @override
  ConsumerState<AddChoreScreen> createState() => _AddChoreScreenState();
}

class _AddChoreScreenState extends ConsumerState<AddChoreScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  ChoreRecurrence _recurrence = ChoreRecurrence.weekly;
  ChoreAssignmentMode _assignmentMode = ChoreAssignmentMode.fairRotation;
  int _pointValue = 1;
  String? _selectedFloorId;
  String? _selectedRoomId;
  String? _fixedAssigneeId;
  List<String> _eligibleUserIds = [];
  DateTime _nextDueAt = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Default: next Monday for weekly
    _nextDueAt = _defaultDueDate(ChoreRecurrence.weekly);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  DateTime _defaultDueDate(ChoreRecurrence r) {
    final now = DateTime.now();
    switch (r) {
      case ChoreRecurrence.daily:
        return now;
      case ChoreRecurrence.weekly:
        // Next Monday
        final daysUntilMonday = (8 - now.weekday) % 7;
        return now.add(Duration(days: daysUntilMonday == 0 ? 7 : daysUntilMonday));
      case ChoreRecurrence.biweekly:
        return now.add(const Duration(days: 14));
      case ChoreRecurrence.monthly:
        return DateTime(now.year, now.month + 1, 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final floors = ref.watch(floorsProvider).valueOrNull ?? [];
    final rooms = ref.watch(roomsProvider).valueOrNull ?? [];
    final users = ref.watch(usersProvider).valueOrNull ?? [];

    final filteredRooms = _selectedFloorId == null
        ? <Room>[]
        : rooms.where((r) => r.floorId == _selectedFloorId).toList();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Add Chore')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Name
            _Section(
              label: 'Chore Name',
              child: TextFormField(
                controller: _nameCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'e.g. Take out the trash'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Name is required' : null,
              ),
            ),
            const SizedBox(height: 16),

            // Description
            _Section(
              label: 'Description (optional)',
              child: TextFormField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(hintText: 'Instructions or notes'),
              ),
            ),
            const SizedBox(height: 16),

            // Frequency
            _Section(
              label: 'Frequency',
              child: _ChipGroup<ChoreRecurrence>(
                values: ChoreRecurrence.values,
                selected: _recurrence,
                labelOf: (r) => switch (r) {
                  ChoreRecurrence.daily => 'Daily',
                  ChoreRecurrence.weekly => 'Weekly',
                  ChoreRecurrence.biweekly => 'Biweekly',
                  ChoreRecurrence.monthly => 'Monthly',
                },
                onSelect: (r) {
                  setState(() {
                    _recurrence = r;
                    _nextDueAt = _defaultDueDate(r);
                  });
                },
              ),
            ),
            const SizedBox(height: 16),

            // Location (optional)
            _Section(
              label: 'Location (optional)',
              child: Column(
                children: [
                  DropdownButtonFormField<String?>(
                    value: _selectedFloorId,
                    hint: const Text('Select floor'),
                    decoration: const InputDecoration(),
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('No floor')),
                      ...floors.map((f) =>
                          DropdownMenuItem(value: f.id, child: Text(f.name))),
                    ],
                    onChanged: (v) => setState(() {
                      _selectedFloorId = v;
                      _selectedRoomId = null;
                    }),
                  ),
                  if (_selectedFloorId != null && filteredRooms.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String?>(
                      value: _selectedRoomId,
                      hint: const Text('Select room'),
                      decoration: const InputDecoration(),
                      items: [
                        const DropdownMenuItem(
                            value: null, child: Text('No room')),
                        ...filteredRooms.map((r) =>
                            DropdownMenuItem(value: r.id, child: Text(r.name))),
                      ],
                      onChanged: (v) => setState(() => _selectedRoomId = v),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Assignment mode
            _Section(
              label: 'Assignment',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ChipGroup<ChoreAssignmentMode>(
                    values: ChoreAssignmentMode.values,
                    selected: _assignmentMode,
                    labelOf: (m) => switch (m) {
                      ChoreAssignmentMode.fairRotation => 'Fair Rotation',
                      ChoreAssignmentMode.fixed => 'Fixed',
                      ChoreAssignmentMode.manual => 'Manual',
                    },
                    onSelect: (m) => setState(() {
                      _assignmentMode = m;
                      _fixedAssigneeId = null;
                      _eligibleUserIds = [];
                    }),
                  ),
                  const SizedBox(height: 12),
                  if (_assignmentMode == ChoreAssignmentMode.fairRotation)
                    _UserMultiSelect(
                      label: 'Eligible members (default: all)',
                      users: users,
                      selected: _eligibleUserIds,
                      onChanged: (ids) =>
                          setState(() => _eligibleUserIds = ids),
                    ),
                  if (_assignmentMode == ChoreAssignmentMode.fixed)
                    DropdownButtonFormField<String?>(
                      value: _fixedAssigneeId,
                      hint: const Text('Select person'),
                      decoration: const InputDecoration(),
                      items: users
                          .map((u) => DropdownMenuItem(
                              value: u.id, child: Text(u.name)))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _fixedAssigneeId = v),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Point value
            _Section(
              label: 'Point Value',
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    color: AppTheme.primary,
                    onPressed: _pointValue > 1
                        ? () => setState(() => _pointValue--)
                        : null,
                  ),
                  Text(
                    '$_pointValue pt${_pointValue == 1 ? '' : 's'}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    color: AppTheme.primary,
                    onPressed: _pointValue < 10
                        ? () => setState(() => _pointValue++)
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // First due date
            _Section(
              label: 'First Due Date',
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined,
                    color: AppTheme.primary),
                title: Text(DateFormat('EEEE, MMM d, y').format(_nextDueAt)),
                onTap: _pickDate,
              ),
            ),
            const SizedBox(height: 32),

            // Save
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Save Chore',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDueAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _nextDueAt = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final users = ref.read(usersProvider).valueOrNull ?? [];
    final eligible = _eligibleUserIds.isNotEmpty
        ? _eligibleUserIds
        : users.map((u) => u.id).toList();

    try {
      await ref.read(choresProvider.notifier).add(
            name: _nameCtrl.text.trim(),
            description: _descCtrl.text.trim().isEmpty
                ? null
                : _descCtrl.text.trim(),
            floorId: _selectedFloorId,
            roomId: _selectedRoomId,
            recurrenceType: _recurrence,
            pointValue: _pointValue,
            assignmentMode: _assignmentMode,
            fixedAssigneeId: _fixedAssigneeId,
            eligibleUserIds: eligible,
            nextDueAt: _nextDueAt,
          );
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

// ── Shared form helpers ────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String label;
  final Widget child;
  const _Section({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary)),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class _ChipGroup<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelect;
  const _ChipGroup(
      {required this.values,
      required this.selected,
      required this.labelOf,
      required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: values
          .map((v) => GestureDetector(
                onTap: () => onSelect(v),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected == v
                        ? AppTheme.primary
                        : AppTheme.chipBg,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    labelOf(v),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected == v
                          ? Colors.white
                          : AppTheme.textPrimary,
                    ),
                  ),
                ),
              ))
          .toList(),
    );
  }
}

class _UserMultiSelect extends StatelessWidget {
  final String label;
  final List<User> users;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  const _UserMultiSelect(
      {required this.label,
      required this.users,
      required this.selected,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) {
      return const Text('No members found',
          style: TextStyle(color: AppTheme.textSecondary));
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: users.map((u) {
        final isSelected = selected.contains(u.id) ||
            (selected.isEmpty); // empty = all
        return FilterChip(
          label: Text(u.name),
          selected: isSelected,
          onSelected: (on) {
            List<String> updated = List.from(selected);
            if (updated.isEmpty) {
              // Currently "all" — start explicit selection
              updated = users.map((x) => x.id).toList();
            }
            if (on) {
              updated.add(u.id);
            } else {
              updated.remove(u.id);
            }
            // If all are now selected, collapse back to empty (all)
            if (updated.length == users.length) updated = [];
            onChanged(updated);
          },
          selectedColor: AppTheme.primary.withValues(alpha: 0.15),
          checkmarkColor: AppTheme.primary,
        );
      }).toList(),
    );
  }
}
