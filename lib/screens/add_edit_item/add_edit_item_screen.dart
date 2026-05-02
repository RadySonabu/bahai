import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/room_tag_dictionary.dart';
import '../../data/models/item.dart';
import '../../data/models/activity_log.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/location_history_entry.dart';
import '../../data/repositories/location_history_repository.dart';
import '../../providers/floor_provider.dart';
import '../../providers/room_provider.dart';
import '../../providers/item_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/item_fields_provider.dart';
import '../../services/activity_log_service.dart';
import '../../services/notification_service.dart';
import '../../shared/widgets/avatar_chip.dart';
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
  final _priceCtrl = TextEditingController();
  final _serialCtrl = TextEditingController();
  final _tagFocusNode = FocusNode();

  String? _selectedFloorId;
  String? _selectedRoomId;
  List<String> _tags = [];
  List<String> _assignedUserIds = [];
  String? _photoPath;
  bool _loading = false;

  // Optional item fields
  int? _quantity;
  int? _minQtyThreshold;
  DateTime? _expiryDate;
  DateTime? _purchaseDate;
  DateTime? _warrantyDate;
  double? _purchasePrice;
  String? _receiptPhotoPath;
  String? _serialNumber;

  bool get _isEditing => widget.itemId != null;
  Item? _existingItem;

  @override
  void initState() {
    super.initState();
    _selectedFloorId = widget.floorId;
    _selectedRoomId = widget.roomId;
    _tagFocusNode.addListener(() => setState(() {}));
  }

  void _loadExistingItem() {
    if (!_isEditing || _existingItem != null) return;
    final items = ref.read(itemsProvider).valueOrNull ?? [];
    try {
      _existingItem = items.firstWhere((i) => i.id == widget.itemId);
      _nameCtrl.text = _existingItem!.name;
      _tags = List<String>.from(_existingItem!.tags);
      _assignedUserIds = List<String>.from(_existingItem!.assignedUserIds);
      _photoPath = _existingItem!.photoPath;
      _selectedRoomId = _existingItem!.roomId;
      _quantity = _existingItem!.quantity;
      _minQtyThreshold = _existingItem!.minQuantityThreshold;
      _expiryDate = _existingItem!.expiryDate;
      _purchaseDate = _existingItem!.purchaseDate;
      _warrantyDate = _existingItem!.warrantyExpiryDate;
      _purchasePrice = _existingItem!.purchasePrice;
      _receiptPhotoPath = _existingItem!.receiptPhotoPath;
      _serialNumber = _existingItem!.serialNumber;
      if (_purchasePrice != null) {
        _priceCtrl.text = _purchasePrice!.toStringAsFixed(2);
      }
      if (_serialNumber != null) {
        _serialCtrl.text = _serialNumber!;
      }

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
    _priceCtrl.dispose();
    _serialCtrl.dispose();
    _tagFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _loadExistingItem();

    final floors = ref.watch(floorsProvider).valueOrNull ?? [];
    final allRooms = ref.watch(roomsProvider).valueOrNull ?? [];
    final allUsers = ref.watch(usersProvider).valueOrNull ?? [];
    final roomsForFloor = _selectedFloorId == null
        ? <dynamic>[]
        : allRooms.where((r) => r.floorId == _selectedFloorId).toList();

    // Validate room selection still valid after floor change
    if (_selectedRoomId != null &&
        roomsForFloor.every((r) => r.id != _selectedRoomId)) {
      _selectedRoomId = null;
    }

    // Get room name for tag suggestions
    final selectedRoom = _selectedRoomId == null
        ? null
        : allRooms.where((r) => r.id == _selectedRoomId).firstOrNull;
    final tagSuggestions =
        RoomTagDictionary.suggestionsFor(selectedRoom?.name);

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

            // Tag suggestions
            if (tagSuggestions.isNotEmpty && _tagFocusNode.hasFocus) ...[
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Suggestions',
                        style: TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary)),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: tagSuggestions.map((tag) {
                          final alreadyAdded = _tags.contains(tag);
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: GestureDetector(
                              onTap: alreadyAdded
                                  ? null
                                  : () => setState(() => _tags.add(tag)),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                    color: alreadyAdded
                                        ? Colors.grey[300]!
                                        : AppTheme.primary,
                                  ),
                                ),
                                child: Text(
                                  tag,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: alreadyAdded
                                        ? Colors.grey[400]
                                        : AppTheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ],

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tagCtrl,
                    focusNode: _tagFocusNode,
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

            const SizedBox(height: 20),

            // ── Assigned To ───────────────────────────────────
            if (allUsers.isNotEmpty) ...[
              _Label('Assigned To'),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: allUsers.map((user) {
                    final isSelected =
                        _assignedUserIds.contains(user.id);
                    return GestureDetector(
                      onTap: () => setState(() {
                        if (isSelected) {
                          _assignedUserIds.remove(user.id);
                        } else {
                          _assignedUserIds.add(user.id);
                        }
                      }),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: AvatarChip(
                          name: user.name,
                          colorHex: user.avatarColor,
                          showLabel: true,
                          selected: isSelected,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],

            // ── Optional item fields (from Settings) ──────────
            Consumer(builder: (_, ref, __) {
              final fields = ref.watch(itemFieldsProvider);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (fields.contains(ItemField.quantity)) ...[
                    const SizedBox(height: 20),
                    _Label('Quantity'),
                    const SizedBox(height: 6),
                    _QuantityStepper(
                      value: _quantity ?? 0,
                      onChanged: (v) =>
                          setState(() => _quantity = v == 0 ? null : v),
                    ),
                    const SizedBox(height: 6),
                    _Label('Alert when below'),
                    const SizedBox(height: 4),
                    _QuantityStepper(
                      value: _minQtyThreshold ?? 0,
                      onChanged: (v) => setState(
                          () => _minQtyThreshold = v == 0 ? null : v),
                      min: 0,
                    ),
                  ],
                  if (fields.contains(ItemField.expiryDate)) ...[
                    const SizedBox(height: 20),
                    _Label('Expiry Date'),
                    const SizedBox(height: 6),
                    _DatePickerField(
                      value: _expiryDate,
                      hint: 'Select expiry date',
                      onChanged: (d) => setState(() => _expiryDate = d),
                    ),
                  ],
                  if (fields.contains(ItemField.purchaseDate)) ...[
                    const SizedBox(height: 16),
                    _Label('Purchase Date'),
                    const SizedBox(height: 6),
                    _DatePickerField(
                      value: _purchaseDate,
                      hint: 'Select purchase date',
                      onChanged: (d) => setState(() => _purchaseDate = d),
                    ),
                  ],
                  if (fields.contains(ItemField.purchasePrice)) ...[
                    const SizedBox(height: 16),
                    _Label('Purchase Price'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _priceCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          hintText: '0.00', prefixText: '\$ '),
                    ),
                  ],
                  if (fields.contains(ItemField.serialNumber)) ...[
                    const SizedBox(height: 16),
                    _Label('Serial Number'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _serialCtrl,
                      decoration: const InputDecoration(
                          hintText: 'e.g. SN-123456'),
                    ),
                  ],
                  if (fields.contains(ItemField.warrantyExpiry)) ...[
                    const SizedBox(height: 16),
                    _Label('Warranty Expiry'),
                    const SizedBox(height: 6),
                    _DatePickerField(
                      value: _warrantyDate,
                      hint: 'Select warranty expiry',
                      onChanged: (d) => setState(() => _warrantyDate = d),
                    ),
                  ],
                  if (fields.contains(ItemField.receiptPhoto)) ...[
                    const SizedBox(height: 16),
                    _Label('Receipt Photo'),
                    const SizedBox(height: 6),
                    _ReceiptPhotoPicker(
                      path: _receiptPhotoPath,
                      onPick: _pickReceiptPhoto,
                      onRemove: () =>
                          setState(() => _receiptPhotoPath = null),
                    ),
                  ],
                ],
              );
            }),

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

  Future<void> _pickReceiptPhoto() async {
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
      setState(() => _receiptPhotoPath = xfile.path);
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

    final parsedPrice = double.tryParse(_priceCtrl.text.trim());
    final serialVal =
        _serialCtrl.text.trim().isEmpty ? null : _serialCtrl.text.trim();

    try {
      // Get room name for notifications
      final allRooms = ref.read(roomsProvider).valueOrNull ?? [];
      final selectedRoom2 = allRooms
          .where((r) => r.id == _selectedRoomId)
          .firstOrNull;
      final roomName = selectedRoom2 != null ? selectedRoom2.name.toString() : '';

      if (_isEditing && _existingItem != null) {
        final roomChanged = _existingItem!.roomId != _selectedRoomId;
        _existingItem!
          ..name = _nameCtrl.text.trim()
          ..roomId = _selectedRoomId!
          ..tags = _tags
          ..photoPath = _photoPath
          ..assignedUserIds = _assignedUserIds
          ..quantity = _quantity
          ..minQuantityThreshold = _minQtyThreshold
          ..expiryDate = _expiryDate
          ..purchaseDate = _purchaseDate
          ..warrantyExpiryDate = _warrantyDate
          ..purchasePrice = parsedPrice
          ..receiptPhotoPath = _receiptPhotoPath
          ..serialNumber = serialVal;
        await ref.read(itemsProvider.notifier).saveItem(_existingItem!);
        await ActivityLogService().log(
          action: ActivityAction.edited,
          entityType: EntityType.item,
          entityId: _existingItem!.id,
          entityName: _existingItem!.name,
        );
        // Auto-track location when room is changed
        if (roomChanged) {
          await _logLocation(
            itemId: _existingItem!.id,
            source: LocationSource.autoEdit,
            rooms: allRooms,
          );
        }
        // Schedule notifications
        if (_expiryDate != null) {
          await NotificationService().scheduleExpiry(
            itemId: _existingItem!.id,
            itemName: _existingItem!.name,
            roomName: roomName,
            expiryDate: _expiryDate!,
          );
        }
        if (_warrantyDate != null) {
          await NotificationService().scheduleWarranty(
            itemId: _existingItem!.id,
            itemName: _existingItem!.name,
            warrantyExpiry: _warrantyDate!,
          );
        }
      } else {
        await ref.read(itemsProvider.notifier).add(
              name: _nameCtrl.text.trim(),
              roomId: _selectedRoomId!,
              tags: _tags,
              photoPath: _photoPath,
              assignedUserIds: _assignedUserIds,
            );
        // Log after add
        final items = ref.read(itemsProvider).valueOrNull ?? [];
        final newItem = items
            .where((i) => i.name == _nameCtrl.text.trim())
            .lastOrNull;
        if (newItem != null) {
          // Save optional fields
          newItem
            ..quantity = _quantity
            ..minQuantityThreshold = _minQtyThreshold
            ..expiryDate = _expiryDate
            ..purchaseDate = _purchaseDate
            ..warrantyExpiryDate = _warrantyDate
            ..purchasePrice = parsedPrice
            ..receiptPhotoPath = _receiptPhotoPath
            ..serialNumber = serialVal;
          await ref.read(itemsProvider.notifier).saveItem(newItem);

          await ActivityLogService().log(
            action: ActivityAction.added,
            entityType: EntityType.item,
            entityId: newItem.id,
            entityName: newItem.name,
          );
          // Record creation location
          await _logLocation(
            itemId: newItem.id,
            source: LocationSource.creation,
            rooms: allRooms,
          );
          // Schedule notifications
          if (_expiryDate != null) {
            await NotificationService().scheduleExpiry(
              itemId: newItem.id,
              itemName: newItem.name,
              roomName: roomName,
              expiryDate: _expiryDate!,
            );
          }
          if (_warrantyDate != null) {
            await NotificationService().scheduleWarranty(
              itemId: newItem.id,
              itemName: newItem.name,
              warrantyExpiry: _warrantyDate!,
            );
          }
        }
      }
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Records a [LocationHistoryEntry] for the currently selected room.
  Future<void> _logLocation({
    required String itemId,
    required LocationSource source,
    required List rooms,
  }) async {
    if (_selectedRoomId == null) return;
    try {
      final allFloors = ref.read(floorsProvider).valueOrNull ?? [];
      final room = rooms.firstWhere(
        (r) => r.id == _selectedRoomId,
        orElse: () => null,
      );
      if (room == null) return;
      final floor = allFloors
          .where((f) => f.id == room.floorId as String)
          .firstOrNull;
      final currentUser = ref.read(activeUserProvider);
      final entry = LocationHistoryEntry(
        id: const Uuid().v4(),
        itemId: itemId,
        floorId: floor?.id ?? '',
        floorName: floor?.name ?? '',
        roomId: room.id as String,
        roomName: room.name as String,
        movedByUserId: currentUser?.id,
        movedByUserName: currentUser?.name,
        source: source,
        timestamp: DateTime.now(),
      );
      await LocationHistoryRepository().save(entry);
    } catch (_) {}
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
              cacheWidth: 1080,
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

class _QuantityStepper extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final int min;

  const _QuantityStepper({
    required this.value,
    required this.onChanged,
    this.min = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: value > min ? () => onChanged(value - 1) : null,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: value > min ? AppTheme.chipBg : Colors.grey[200],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.remove,
              size: 18,
              color: value > min ? AppTheme.primary : Colors.grey[400],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Text(
          '$value',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(width: 16),
        GestureDetector(
          onTap: () => onChanged(value + 1),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.chipBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.add, size: 18, color: AppTheme.primary),
          ),
        ),
      ],
    );
  }
}

class _DatePickerField extends StatelessWidget {
  final DateTime? value;
  final String hint;
  final ValueChanged<DateTime?> onChanged;

  const _DatePickerField({
    required this.value,
    required this.hint,
    required this.onChanged,
  });

  String _format(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) onChanged(picked);
      },
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                size: 18, color: AppTheme.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                value != null ? _format(value!) : hint,
                style: TextStyle(
                  fontSize: 14,
                  color: value != null
                      ? AppTheme.textPrimary
                      : AppTheme.textSecondary,
                ),
              ),
            ),
            if (value != null)
              GestureDetector(
                onTap: () => onChanged(null),
                child: const Icon(Icons.close,
                    size: 16, color: AppTheme.textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReceiptPhotoPicker extends StatelessWidget {
  final String? path;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  const _ReceiptPhotoPicker({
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
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(path!),
              width: double.infinity,
              height: 120,
              fit: BoxFit.cover,
              cacheWidth: 800,
            ),
          ),
          Positioned(
            top: 6,
            right: 6,
            child: Row(
              children: [
                _IconBtn(icon: Icons.edit, onTap: onPick, color: AppTheme.primary),
                const SizedBox(width: 4),
                _IconBtn(icon: Icons.close, onTap: onRemove, color: Colors.red),
              ],
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: onPick,
      child: Container(
        height: 80,
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.3),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined,
                color: AppTheme.primary, size: 24),
            SizedBox(width: 8),
            Text(
              'Tap to add receipt photo',
              style:
                  TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
