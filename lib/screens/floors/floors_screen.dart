import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/floor.dart';
import '../../data/models/room.dart';
import '../../providers/floor_provider.dart';
import '../../providers/room_provider.dart';
import '../../providers/item_provider.dart';
import '../../providers/selected_floor_provider.dart';
import '../../providers/altitude_provider.dart';
import '../../shared/widgets/room_card_widget.dart';
import '../../shared/widgets/moving_mode_banner.dart';

// ConsumerStatefulWidget so we can use ref.listen for auto-selection.
// Using addPostFrameCallback inside ConsumerWidget.build is an anti-pattern:
// it fires on every rebuild cycle and schedules cascading state mutations
// during add-room flows, which contributes to _dependents.isEmpty assertions.
class FloorsScreen extends ConsumerStatefulWidget {
  const FloorsScreen({super.key});

  @override
  ConsumerState<FloorsScreen> createState() => _FloorsScreenState();
}

class _FloorsScreenState extends ConsumerState<FloorsScreen> {
  @override
  Widget build(BuildContext context) {
    final floorsAsync = ref.watch(floorsProvider);
    final floors = floorsAsync.valueOrNull ?? [];

    // Auto-select first floor whenever the selection becomes null while floors
    // exist (e.g. on first load, or after deleting the selected floor).
    // ref.listen is designed to be called in build for exactly this purpose —
    // it fires the callback AFTER the current build, not during.
    ref.listen<AsyncValue<List<Floor>>>(floorsProvider, (_, next) {
      final list = next.valueOrNull ?? [];
      if (list.isEmpty) return;
      final selectedId = ref.read(selectedFloorIdProvider);
      if (selectedId == null) {
        ref.read(selectedFloorIdProvider.notifier).state = list.first.id;
      }
    });

    // select on id only — the elevator panel rebuilds only when the detected
    // floor actually changes, not on every barometer tick.
    final detectedFloorId = ref.watch(
      currentFloorProvider.select((f) => f?.id),
    );
    final detectedFloor = floors.where((f) => f.id == detectedFloorId).firstOrNull;

    final selectedId = ref.watch(selectedFloorIdProvider);

    final activeFloor = floors.isEmpty
        ? null
        : floors.firstWhere(
            (f) => f.id == selectedId,
            orElse: () => floors.first,
          );

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('My Home'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_outlined),
            tooltip: 'Search items',
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: Column(
        children: [
          const MovingModeBanner(),
          Expanded(
            child: floors.isEmpty
                ? _buildEmpty(context)
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Elevator Panel ───────────────────────────
                      _ElevatorPanel(
                        floors: floors,
                        selectedId: activeFloor?.id,
                        detectedFloorId: detectedFloor?.id,
                        onSelect: (id) =>
                            ref.read(selectedFloorIdProvider.notifier).state =
                                id,
                        onAdd: () => _showAddFloorDialog(context),
                        onEdit: (floor) =>
                            _showEditFloorDialog(context, floor),
                        onDelete: (floor) =>
                            _confirmDeleteFloor(context, floor, floors.length),
                      ),
                      // ── Room Grid ────────────────────────────────
                      Expanded(
                        child: activeFloor == null
                            ? const SizedBox()
                            : _RoomGrid(floor: activeFloor),
                      ),
                    ],
                  ),
          ),
        ],
      ),
      floatingActionButton: activeFloor == null
          ? null
          : FloatingActionButton(
              heroTag: 'floors_fab',
              onPressed: () => _showAddRoomDialog(context, activeFloor.id),
              child: const Icon(Icons.add),
            ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.domain_outlined, size: 64, color: AppTheme.textSecondary),
          const SizedBox(height: 16),
          const Text(
            'No floors yet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 8),
          const Text(
            'Go to Settings to set up your home.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.settings),
            label: const Text('Open Settings'),
            onPressed: () => context.push('/settings'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(180, 48)),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddFloorDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => _FloorDialog(
        title: 'Add Floor',
        controller: ctrl,
        onSave: (name) => ref.read(floorsProvider.notifier).add(name),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _showEditFloorDialog(BuildContext context, Floor floor) async {
    final ctrl = TextEditingController(text: floor.name);
    await showDialog(
      context: context,
      builder: (_) => _FloorDialog(
        title: 'Rename Floor',
        controller: ctrl,
        onSave: (name) =>
            ref.read(floorsProvider.notifier).updateName(floor.id, name),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _showAddRoomDialog(BuildContext context, String floorId) async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (_) => _RoomDialog(
        title: 'Add Room',
        controller: ctrl,
        onSave: (name) => ref.read(roomsProvider.notifier).add(name, floorId),
      ),
    );
    ctrl.dispose();
  }

  void _confirmDeleteFloor(BuildContext context, Floor floor, int total) {
    if (total <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must have at least one floor.')),
      );
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Floor'),
        content: Text(
          'Delete "${floor.name}" and all its rooms and items?',
        ),
        actions: [
          TextButton(
            onPressed: () => dialogContext.pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () {
              dialogContext.pop(); // dismiss FIRST
              _deleteFloor(floor); // then async work
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteFloor(Floor floor) async {
    await ref.read(roomsProvider.notifier).deleteByFloor(floor.id);
    await ref.read(floorsProvider.notifier).delete(floor.id);
    ref.read(selectedFloorIdProvider.notifier).state = null;
  }
}

// ── Elevator Panel ─────────────────────────────────────────────────────────

class _ElevatorPanel extends StatelessWidget {
  final List<Floor> floors;
  final String? selectedId;
  final String? detectedFloorId; // from barometer
  final ValueChanged<String> onSelect;
  final VoidCallback onAdd;
  final ValueChanged<Floor> onEdit;
  final ValueChanged<Floor> onDelete;

  const _ElevatorPanel({
    required this.floors,
    required this.selectedId,
    required this.detectedFloorId,
    required this.onSelect,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    // Highest order at top (mimics real building)
    final sorted = List<Floor>.from(floors)
      ..sort((a, b) => b.order.compareTo(a.order));

    return Container(
      width: 110,
      margin: const EdgeInsets.all(12),
      child: Column(
        children: [
          Expanded(
            child: ListView.separated(
              itemCount: sorted.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final floor = sorted[i];
                final isSelected = floor.id == selectedId;
                final isDetected = floor.id == detectedFloorId;
                return GestureDetector(
                  onTap: () => onSelect(floor.id),
                  onLongPress: () => _showOptions(context, floor),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 80,
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primary : AppTheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      // detected floor gets a green border even when not selected
                      border: isDetected && !isSelected
                          ? Border.all(
                              color: AppTheme.primary,
                              width: 2,
                            )
                          : null,
                      boxShadow: [
                        BoxShadow(
                          color: isSelected
                              ? AppTheme.primary.withValues(alpha: 0.4)
                              : isDetected
                                  ? AppTheme.primary.withValues(alpha: 0.18)
                                  : const Color(0x0A000000),
                          blurRadius: isSelected || isDetected ? 14 : 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        // Main content
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.domain,
                                color: isSelected
                                    ? Colors.white
                                    : AppTheme.primary,
                                size: 22,
                              ),
                              const SizedBox(height: 4),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: Text(
                                  floor.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? Colors.white
                                        : AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // "You are here" pulsing dot
                        if (isDetected)
                          Positioned(
                            top: 7,
                            right: 7,
                            child: _PulsingDot(light: isSelected),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onAdd,
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.chipBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: Icon(Icons.add, color: AppTheme.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showOptions(BuildContext context, Floor floor) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text('Rename "${floor.name}"'),
              onTap: () {
                sheetContext.pop();
                onEdit(floor);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Delete Floor', style: TextStyle(color: Colors.red)),
              onTap: () {
                sheetContext.pop();
                onDelete(floor);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ── Pulsing "you are here" dot ─────────────────────────────────────────────

class _PulsingDot extends StatefulWidget {
  final bool light;
  const _PulsingDot({required this.light});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.light ? Colors.white : AppTheme.primary;
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.6),
              blurRadius: 4,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Room Grid ──────────────────────────────────────────────────────────────

class _RoomGrid extends ConsumerWidget {
  final Floor floor;
  const _RoomGrid({required this.floor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomsValue = ref.watch(roomsByFloorProvider(floor.id));
    final allItems = ref.watch(itemsProvider).valueOrNull ?? [];

    return roomsValue.when(
      loading: () =>
          const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (rooms) {
        if (rooms.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.door_front_door_outlined,
                      size: 48, color: AppTheme.textSecondary),
                  const SizedBox(height: 12),
                  Text(
                    'No rooms in ${floor.name}',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tap + to add a room',
                    style: TextStyle(
                        color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(0, 12, 12, 80),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.1,
          ),
          itemCount: rooms.length,
          itemBuilder: (_, i) {
            final room = rooms[i];
            final count = allItems.where((it) => it.roomId == room.id).length;
            return _RoomCardWithMenu(room: room, itemCount: count);
          },
        );
      },
    );
  }
}

// ConsumerWidget so ref is always fresh — storing WidgetRef as a field in a
// StatelessWidget is an anti-pattern that can surface stale-ref bugs when the
// widget tree rebuilds but the stored ref does not update.
class _RoomCardWithMenu extends ConsumerWidget {
  final Room room;
  final int itemCount;

  const _RoomCardWithMenu({
    required this.room,
    required this.itemCount,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onLongPress: () => _showOptions(context, ref),
      child: RoomCardWidget(room: room, itemCount: itemCount),
    );
  }

  void _showOptions(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text('Rename "${room.name}"'),
              onTap: () {
                sheetContext.pop();
                _showEditDialog(context, ref);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Delete Room', style: TextStyle(color: Colors.red)),
              onTap: () {
                sheetContext.pop();
                _confirmDelete(context, ref);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditDialog(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController(text: room.name);
    await showDialog(
      context: context,
      builder: (_) => _RoomDialog(
        title: 'Rename Room',
        controller: ctrl,
        onSave: (name) {
          room.name = name;
          ref.read(roomsProvider.notifier).saveRoom(room);
        },
      ),
    );
    ctrl.dispose();
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Room'),
        content: Text('Delete "${room.name}" and all its items?'),
        actions: [
          TextButton(
            onPressed: () => dialogContext.pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () {
              dialogContext.pop();
              ref.read(roomsProvider.notifier).delete(room.id);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ── Dialogs ────────────────────────────────────────────────────────────────

class _FloorDialog extends StatelessWidget {
  final String title;
  final TextEditingController controller;
  final ValueChanged<String> onSave;

  const _FloorDialog({
    required this.title,
    required this.controller,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Floor name'),
        textCapitalization: TextCapitalization.words,
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            final name = controller.text.trim();
            if (name.isNotEmpty) {
              onSave(name);
              context.pop();
            }
          },
          child: const Text('Save', style: TextStyle(color: AppTheme.primary)),
        ),
      ],
    );
  }
}

class _RoomDialog extends StatelessWidget {
  final String title;
  final TextEditingController controller;
  final ValueChanged<String> onSave;

  const _RoomDialog({
    required this.title,
    required this.controller,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Room name'),
        textCapitalization: TextCapitalization.words,
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            final name = controller.text.trim();
            if (name.isNotEmpty) {
              onSave(name);
              context.pop();
            }
          },
          child: const Text('Save', style: TextStyle(color: AppTheme.primary)),
        ),
      ],
    );
  }
}
