import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/item.dart';
import '../../providers/floor_provider.dart';
import '../../providers/room_provider.dart';
import '../../providers/item_provider.dart';
import '../../shared/widgets/tag_chip.dart';

class AddEditItemScreen extends ConsumerStatefulWidget {
  final String? itemId;   // non-null → edit mode
  final String? roomId;   // pre-filled from context
  final String? floorId;  // pre-filled from context

  const AddEditItemScreen({
    super.key,
    this.itemId,
    this.roomId,
    this.floorId,
  });

  @override
  ConsumerState<AddEditItemScreen> createState() => _AddEditItemScreenState();
}

class _AddEditItemScreenState extends ConsumerState<AddEditItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();

  String? _selectedFloorId;
  String? _selectedRoomId;
  List<String> _tags = [];
  String? _photoPath;
  bool _loading = false;

  bool get _isEditing => widget.itemId != null;
  Item? _existingItem;

  @override
  void initState() {
    super.initState();
    _selectedFloorId = widget.floorId;
    _selectedRoomId = widget.roomId;
  }

  void _loadExistingItem() {
    if (!_isEditing || _existingItem != null) return;
    final items = ref.read(itemsProvider).valueOrNull ?? [];
    try {
      _existingItem = items.firstWhere((i) => i.id == widget.itemId);
      _nameCtrl.text = _existingItem!.name;
      _tags = List<String>.from(_existingItem!.tags);
      _photoPath = _existingItem!.photoPath;
      _selectedRoomId = _existingItem!.roomId;

      final rooms = ref.read(roomsProvider).valueOrNull ?? [];
      try {
        final room = rooms.firstWhere((r) => r.id == _selectedRoomId);
        _selectedFloorId = room.floorId;
      } catch (_) {}
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _tagCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _loadExistingItem();

    final floors = ref.watch(floorsProvider).valueOrNull ?? [];
    final allRooms = ref.watch(roomsProvider).valueOrNull ?? [];
    final roomsForFloor = _selectedFloorId == null
        ? <dynamic>[]
        : allRooms.where((r) => r.floorId == _selectedFloorId).toList();

    // Validate room selection still valid after floor change
    if (_selectedRoomId != null &&
        roomsForFloor.every((r) => r.id != _selectedRoomId)) {
      _selectedRoomId = null;
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Item' : 'Add Item'),
        leading: const BackButton(),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Photo picker ─────────────────────────────────
            _PhotoPicker(
              path: _photoPath,
              onPick: _pickPhoto,
              onRemove: () => setState(() => _photoPath = null),
            ),
            const SizedBox(height: 20),

            // ── Name ─────────────────────────────────────────
            _Label('Item Name *'),
            const SizedBox(height: 6),
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'e.g. Rice Cooker'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            ),
            const SizedBox(height: 20),

            // ── Floor ────────────────────────────────────────
            _Label('Floor'),
            const SizedBox(height: 6),
            _GreenDropdown<String>(
              value: _selectedFloorId,
              hint: 'Select floor',
              items: floors
                  .map((f) => DropdownMenuItem(value: f.id, child: Text(f.name)))
                  .toList(),
              onChanged: (v) => setState(() {
                _selectedFloorId = v;
                _selectedRoomId = null;
              }),
            ),
            const SizedBox(height: 16),

            // ── Room ─────────────────────────────────────────
            _Label('Room *'),
            const SizedBox(height: 6),
            _GreenDropdown<String>(
              value: _selectedRoomId,
              hint: _selectedFloorId == null
                  ? 'Select floor first'
                  : 'Select room',
              items: roomsForFloor
                  .map((r) => DropdownMenuItem(value: r.id as String, child: Text(r.name as String)))
                  .toList(),
              onChanged: _selectedFloorId == null
                  ? null
                  : (v) => setState(() => _selectedRoomId = v),
              validator: (v) =>
                  v == null ? 'Please select a room' : null,
            ),
            const SizedBox(height: 20),

            // ── Tags ─────────────────────────────────────────
            _Label('Tags'),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tagCtrl,
                    decoration: const InputDecoration(hintText: 'Add tag…'),
                    textCapitalization: TextCapitalization.none,
                    onSubmitted: _addTag,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _addTag(_tagCtrl.text),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.add, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
            if (_tags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _tags
                    .map((t) => TagChip(
                          label: t,
                          onDeleted: () =>
                              setState(() => _tags.remove(t)),
                        ))
                    .toList(),
              ),
            ],

            const SizedBox(height: 32),

            // ── Save Button ───────────────────────────────────
            ElevatedButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text(_isEditing ? 'Update Item' : 'Save Item'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _addTag(String val) {
    final tag = val.trim().toLowerCase();
    if (tag.isNotEmpty && !_tags.contains(tag)) {
      setState(() => _tags.add(tag));
    }
    _tagCtrl.clear();
  }

  Future<void> _pickPhoto() async {
    final choice = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take Photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null) return;

    final picker = ImagePicker();
    final xfile = await picker.pickImage(
      source: choice,
      maxWidth: 1080,
      imageQuality: 80,
    );
    if (xfile != null) {
      setState(() => _photoPath = xfile.path);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRoomId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a room')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      if (_isEditing && _existingItem != null) {
        _existingItem!
          ..name = _nameCtrl.text.trim()
          ..roomId = _selectedRoomId!
          ..tags = _tags
          ..photoPath = _photoPath;
        await ref.read(itemsProvider.notifier).saveItem(_existingItem!);
      } else {
        await ref.read(itemsProvider.notifier).add(
              name: _nameCtrl.text.trim(),
              roomId: _selectedRoomId!,
              tags: _tags,
              photoPath: _photoPath,
            );
      }
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

// ── Sub-widgets ────────────────────────────────────────────────────────────

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 14,
          color: AppTheme.textPrimary,
        ),
      );
}

class _GreenDropdown<T> extends StatelessWidget {
  final T? value;
  final String hint;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? Function(T?)? validator;

  const _GreenDropdown({
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF0F0F0),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primary, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      dropdownColor: Colors.white,
      icon: const Icon(Icons.keyboard_arrow_down, color: AppTheme.textSecondary),
    );
  }
}

class _PhotoPicker extends StatelessWidget {
  final String? path;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  const _PhotoPicker({
    required this.path,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    if (path != null && File(path!).existsSync()) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(path!),
              width: double.infinity,
              height: 200,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Row(
              children: [
                _IconBtn(
                  icon: Icons.edit,
                  onTap: onPick,
                  color: AppTheme.primary,
                ),
                const SizedBox(width: 6),
                _IconBtn(
                  icon: Icons.close,
                  onTap: onRemove,
                  color: Colors.red,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: onPick,
      child: Container(
        height: 160,
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.3),
            style: BorderStyle.solid,
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined,
                color: AppTheme.primary, size: 36),
            SizedBox(height: 8),
            Text(
              'Tap to add photo',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const _IconBtn({required this.icon, required this.onTap, required this.color});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}
