import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/emergency_info.dart';
import '../../data/models/user.dart';
import '../../providers/emergency_provider.dart';
import '../../providers/user_provider.dart';

const _uuid = Uuid();

class EditMemberProfileScreen extends ConsumerStatefulWidget {
  final String userId;
  const EditMemberProfileScreen({super.key, required this.userId});

  @override
  ConsumerState<EditMemberProfileScreen> createState() =>
      _EditMemberProfileScreenState();
}

class _EditMemberProfileScreenState
    extends ConsumerState<EditMemberProfileScreen> {
  bool _loading = true;
  bool _saving = false;
  late MemberEmergencyProfile _profile;
  late User _user;

  String? _bloodType;
  List<String> _allergies = [];
  List<String> _medicalConditions = [];
  List<String> _medications = [];

  final _ec1NameCtrl = TextEditingController();
  final _ec1RelCtrl = TextEditingController();
  final _ec1PhoneCtrl = TextEditingController();
  final _ec2NameCtrl = TextEditingController();
  final _ec2RelCtrl = TextEditingController();
  final _ec2PhoneCtrl = TextEditingController();
  final _doctorNameCtrl = TextEditingController();
  final _doctorPhoneCtrl = TextEditingController();
  final _insuranceCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final users = ref.read(usersProvider).valueOrNull ?? [];
    final user = users.where((u) => u.id == widget.userId).firstOrNull;
    if (user == null) {
      if (mounted) context.pop();
      return;
    }
    _user = user;

    final profile = await ref
        .read(memberProfilesProvider.notifier)
        .getOrCreateForUser(widget.userId, user.name);

    setState(() {
      _profile = profile;
      _bloodType = profile.bloodType;
      _allergies = List.from(profile.allergies);
      _medicalConditions = List.from(profile.medicalConditions);
      _medications = List.from(profile.currentMedications);
      _ec1NameCtrl.text = profile.emergencyContactName ?? '';
      _ec1RelCtrl.text = profile.emergencyContactRelation ?? '';
      _ec1PhoneCtrl.text = profile.emergencyContactPhone ?? '';
      _ec2NameCtrl.text = profile.emergencyContactName2 ?? '';
      _ec2RelCtrl.text = profile.emergencyContactRelation2 ?? '';
      _ec2PhoneCtrl.text = profile.emergencyContactPhone2 ?? '';
      _doctorNameCtrl.text = profile.doctorName ?? '';
      _doctorPhoneCtrl.text = profile.doctorPhone ?? '';
      _insuranceCtrl.text = profile.insuranceId ?? '';
      _notesCtrl.text = profile.specialNotes ?? '';
      _loading = false;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _ec1NameCtrl, _ec1RelCtrl, _ec1PhoneCtrl,
      _ec2NameCtrl, _ec2RelCtrl, _ec2PhoneCtrl,
      _doctorNameCtrl, _doctorPhoneCtrl, _insuranceCtrl, _notesCtrl,
    ]) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
          title: Text('${_user.name}\'s Emergency Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Blood Type
          _header('Blood Type'),
          DropdownButtonFormField<String?>(
            value: _bloodType,
            hint: const Text('Select blood type'),
            items: [
              const DropdownMenuItem(value: null, child: Text('Unknown / Not set')),
              ...bloodTypes.map((t) =>
                  DropdownMenuItem(value: t, child: Text(t))),
            ],
            onChanged: (v) => setState(() => _bloodType = v),
          ),

          // Allergies
          _header('Allergies'),
          _ChipInput(
            items: _allergies,
            hint: 'Add allergy (e.g. Penicillin)',
            chipColor: Colors.red,
            onChanged: (v) => setState(() => _allergies = v),
          ),

          // Medical Conditions
          _header('Medical Conditions'),
          _ChipInput(
            items: _medicalConditions,
            hint: 'Add condition (e.g. Diabetes)',
            chipColor: Colors.amber,
            onChanged: (v) => setState(() => _medicalConditions = v),
          ),

          // Medications
          _header('Current Medications'),
          _ChipInput(
            items: _medications,
            hint: 'Add medication',
            chipColor: Colors.blue,
            onChanged: (v) => setState(() => _medications = v),
          ),

          // Emergency Contact 1
          _header('Emergency Contact 1'),
          _field('Name', _ec1NameCtrl),
          _field('Relation', _ec1RelCtrl, hint: 'e.g. Spouse'),
          _field('Phone', _ec1PhoneCtrl, keyboard: TextInputType.phone),

          // Emergency Contact 2
          _header('Emergency Contact 2'),
          _field('Name', _ec2NameCtrl),
          _field('Relation', _ec2RelCtrl),
          _field('Phone', _ec2PhoneCtrl, keyboard: TextInputType.phone),

          // Doctor
          _header('Doctor'),
          _field('Name', _doctorNameCtrl),
          _field('Phone', _doctorPhoneCtrl, keyboard: TextInputType.phone),

          // Insurance
          _header('Insurance'),
          _field('Insurance ID', _insuranceCtrl),

          // Notes
          _header('Special Notes'),
          _field('Notes (medical conditions, instructions...)',
              _notesCtrl, maxLines: 3),

          const SizedBox(height: 32),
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
                  : const Text('Save Profile',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
        child: Text(title,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppTheme.primary)),
      );

  Widget _field(String label, TextEditingController ctrl,
      {String? hint, TextInputType? keyboard, int maxLines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          controller: ctrl,
          keyboardType: keyboard,
          maxLines: maxLines,
          decoration: InputDecoration(labelText: label, hintText: hint),
        ),
      );

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      _profile.bloodType = _bloodType;
      _profile.allergies = _allergies;
      _profile.medicalConditions = _medicalConditions;
      _profile.currentMedications = _medications;
      _profile.emergencyContactName =
          _ec1NameCtrl.text.trim().isEmpty ? null : _ec1NameCtrl.text.trim();
      _profile.emergencyContactRelation =
          _ec1RelCtrl.text.trim().isEmpty ? null : _ec1RelCtrl.text.trim();
      _profile.emergencyContactPhone =
          _ec1PhoneCtrl.text.trim().isEmpty ? null : _ec1PhoneCtrl.text.trim();
      _profile.emergencyContactName2 =
          _ec2NameCtrl.text.trim().isEmpty ? null : _ec2NameCtrl.text.trim();
      _profile.emergencyContactRelation2 =
          _ec2RelCtrl.text.trim().isEmpty ? null : _ec2RelCtrl.text.trim();
      _profile.emergencyContactPhone2 =
          _ec2PhoneCtrl.text.trim().isEmpty ? null : _ec2PhoneCtrl.text.trim();
      _profile.doctorName =
          _doctorNameCtrl.text.trim().isEmpty ? null : _doctorNameCtrl.text.trim();
      _profile.doctorPhone =
          _doctorPhoneCtrl.text.trim().isEmpty ? null : _doctorPhoneCtrl.text.trim();
      _profile.insuranceId =
          _insuranceCtrl.text.trim().isEmpty ? null : _insuranceCtrl.text.trim();
      _profile.specialNotes =
          _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim();

      await ref.read(memberProfilesProvider.notifier).save(_profile);
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

// ── Chip Input ─────────────────────────────────────────────────────────────

class _ChipInput extends StatefulWidget {
  final List<String> items;
  final String hint;
  final Color chipColor;
  final ValueChanged<List<String>> onChanged;
  const _ChipInput(
      {required this.items,
      required this.hint,
      required this.chipColor,
      required this.onChanged});

  @override
  State<_ChipInput> createState() => _ChipInputState();
}

class _ChipInputState extends State<_ChipInput> {
  late List<String> _items;
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _items = List.from(widget.items);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _items
              .map((item) => Chip(
                    label: Text(item,
                        style: TextStyle(
                            color: widget.chipColor, fontSize: 13)),
                    backgroundColor:
                        widget.chipColor.withValues(alpha: 0.1),
                    side: BorderSide(
                        color: widget.chipColor.withValues(alpha: 0.4)),
                    deleteIconColor: widget.chipColor,
                    onDeleted: () {
                      setState(() => _items.remove(item));
                      widget.onChanged(_items);
                    },
                  ))
              .toList(),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                decoration: InputDecoration(
                    hintText: widget.hint,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10)),
                onSubmitted: _add,
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => _add(_ctrl.text),
              child: const Text('Add'),
            ),
          ],
        ),
      ],
    );
  }

  void _add(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || _items.contains(trimmed)) {
      _ctrl.clear();
      return;
    }
    setState(() => _items.add(trimmed));
    widget.onChanged(_items);
    _ctrl.clear();
  }
}
