import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/emergency_info.dart';
import '../../providers/emergency_provider.dart';

class EditHouseholdEmergencyScreen extends ConsumerStatefulWidget {
  const EditHouseholdEmergencyScreen({super.key});

  @override
  ConsumerState<EditHouseholdEmergencyScreen> createState() =>
      _EditHouseholdEmergencyScreenState();
}

class _EditHouseholdEmergencyScreenState
    extends ConsumerState<EditHouseholdEmergencyScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _addressCtrl;
  late TextEditingController _emergencyNumCtrl;
  late TextEditingController _hospitalNameCtrl;
  late TextEditingController _hospitalAddrCtrl;
  late TextEditingController _hospitalPhoneCtrl;
  late TextEditingController _policeCtrl;
  late TextEditingController _policePhoneCtrl;
  late TextEditingController _fireCtrl;
  late TextEditingController _firePhoneCtrl;
  late TextEditingController _insuranceProviderCtrl;
  late TextEditingController _insurancePolicyCtrl;
  late TextEditingController _insurancePhoneCtrl;
  late TextEditingController _notesCtrl;

  Map<String, String> _utilityNumbers = {};
  bool _loading = true;
  bool _saving = false;
  late HouseholdEmergencyInfo _info;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _info = await ref.read(emergencyInfoProvider.notifier).getOrCreate();
    setState(() {
      _addressCtrl = TextEditingController(text: _info.homeAddress);
      _emergencyNumCtrl =
          TextEditingController(text: _info.emergencyNumber);
      _hospitalNameCtrl =
          TextEditingController(text: _info.nearestHospitalName ?? '');
      _hospitalAddrCtrl =
          TextEditingController(text: _info.nearestHospitalAddress ?? '');
      _hospitalPhoneCtrl =
          TextEditingController(text: _info.nearestHospitalPhone ?? '');
      _policeCtrl = TextEditingController(
          text: _info.nearestPoliceStation ?? '');
      _policePhoneCtrl =
          TextEditingController(text: _info.nearestPolicePhone ?? '');
      _fireCtrl = TextEditingController(
          text: _info.nearestFireStation ?? '');
      _firePhoneCtrl =
          TextEditingController(text: _info.nearestFirePhone ?? '');
      _insuranceProviderCtrl =
          TextEditingController(text: _info.insuranceProvider ?? '');
      _insurancePolicyCtrl =
          TextEditingController(text: _info.insurancePolicyNumber ?? '');
      _insurancePhoneCtrl =
          TextEditingController(text: _info.insurancePhone ?? '');
      _notesCtrl =
          TextEditingController(text: _info.additionalNotes ?? '');
      _utilityNumbers = Map.from(_info.utilityEmergencyNumbers);
      _loading = false;
    });
  }

  @override
  void dispose() {
    for (final ctrl in [
      _addressCtrl,
      _emergencyNumCtrl,
      _hospitalNameCtrl,
      _hospitalAddrCtrl,
      _hospitalPhoneCtrl,
      _policeCtrl,
      _policePhoneCtrl,
      _fireCtrl,
      _firePhoneCtrl,
      _insuranceProviderCtrl,
      _insurancePolicyCtrl,
      _insurancePhoneCtrl,
      _notesCtrl,
    ]) {
      ctrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Edit Emergency Info')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _header('Home'),
            _field('Home Address', _addressCtrl,
                hint: '123 Main St, City'),
            _field('Emergency Number', _emergencyNumCtrl,
                hint: '911', keyboardType: TextInputType.phone),

            _header('Nearest Hospital'),
            _field('Name', _hospitalNameCtrl),
            _field('Address', _hospitalAddrCtrl),
            _field('Phone', _hospitalPhoneCtrl,
                keyboardType: TextInputType.phone),

            _header('Nearest Police Station'),
            _field('Name', _policeCtrl),
            _field('Phone', _policePhoneCtrl,
                keyboardType: TextInputType.phone),

            _header('Nearest Fire Station'),
            _field('Name', _fireCtrl),
            _field('Phone', _firePhoneCtrl,
                keyboardType: TextInputType.phone),

            _header('Insurance'),
            _field('Provider', _insuranceProviderCtrl),
            _field('Policy Number', _insurancePolicyCtrl),
            _field('Phone', _insurancePhoneCtrl,
                keyboardType: TextInputType.phone),

            _header('Utility Emergency Contacts'),
            _UtilityEditor(
              numbers: _utilityNumbers,
              onChanged: (m) => setState(() => _utilityNumbers = m),
            ),

            _header('Additional Notes'),
            _field('Notes', _notesCtrl, maxLines: 3),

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
                    : const Text('Save',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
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
      {String? hint,
      TextInputType? keyboardType,
      int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(labelText: label, hintText: hint),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      _info.homeAddress = _addressCtrl.text.trim();
      _info.emergencyNumber = _emergencyNumCtrl.text.trim().isEmpty
          ? '911'
          : _emergencyNumCtrl.text.trim();
      _info.nearestHospitalName =
          _hospitalNameCtrl.text.trim().isEmpty ? null : _hospitalNameCtrl.text.trim();
      _info.nearestHospitalAddress =
          _hospitalAddrCtrl.text.trim().isEmpty ? null : _hospitalAddrCtrl.text.trim();
      _info.nearestHospitalPhone =
          _hospitalPhoneCtrl.text.trim().isEmpty ? null : _hospitalPhoneCtrl.text.trim();
      _info.nearestPoliceStation =
          _policeCtrl.text.trim().isEmpty ? null : _policeCtrl.text.trim();
      _info.nearestPolicePhone =
          _policePhoneCtrl.text.trim().isEmpty ? null : _policePhoneCtrl.text.trim();
      _info.nearestFireStation =
          _fireCtrl.text.trim().isEmpty ? null : _fireCtrl.text.trim();
      _info.nearestFirePhone =
          _firePhoneCtrl.text.trim().isEmpty ? null : _firePhoneCtrl.text.trim();
      _info.insuranceProvider =
          _insuranceProviderCtrl.text.trim().isEmpty ? null : _insuranceProviderCtrl.text.trim();
      _info.insurancePolicyNumber =
          _insurancePolicyCtrl.text.trim().isEmpty ? null : _insurancePolicyCtrl.text.trim();
      _info.insurancePhone =
          _insurancePhoneCtrl.text.trim().isEmpty ? null : _insurancePhoneCtrl.text.trim();
      _info.additionalNotes =
          _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim();
      _info.utilityEmergencyNumbers = _utilityNumbers;

      await ref.read(emergencyInfoProvider.notifier).save(_info);
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _UtilityEditor extends StatefulWidget {
  final Map<String, String> numbers;
  final ValueChanged<Map<String, String>> onChanged;
  const _UtilityEditor({required this.numbers, required this.onChanged});

  @override
  State<_UtilityEditor> createState() => _UtilityEditorState();
}

class _UtilityEditorState extends State<_UtilityEditor> {
  late Map<String, String> _map;
  final List<(TextEditingController, TextEditingController)> _ctrls = [];

  @override
  void initState() {
    super.initState();
    _map = Map.from(widget.numbers);
    // Initialize one pair per entry, plus one empty pair
    for (final e in _map.entries) {
      _ctrls.add((
        TextEditingController(text: e.key),
        TextEditingController(text: e.value),
      ));
    }
    if (_ctrls.isEmpty) {
      _ctrls.add(
          (TextEditingController(text: 'Electric'), TextEditingController()));
    }
  }

  @override
  void dispose() {
    for (final pair in _ctrls) {
      pair.$1.dispose();
      pair.$2.dispose();
    }
    super.dispose();
  }

  void _notify() {
    final map = <String, String>{};
    for (final pair in _ctrls) {
      final k = pair.$1.text.trim();
      final v = pair.$2.text.trim();
      if (k.isNotEmpty && v.isNotEmpty) map[k] = v;
    }
    widget.onChanged(map);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ..._ctrls.asMap().entries.map((entry) {
          final i = entry.key;
          final pair = entry.value;
          return Row(
            children: [
              Expanded(
                  child: TextFormField(
                controller: pair.$1,
                decoration: const InputDecoration(hintText: 'Utility (e.g. Gas)'),
                onChanged: (_) => _notify(),
              )),
              const SizedBox(width: 8),
              Expanded(
                  child: TextFormField(
                controller: pair.$2,
                decoration: const InputDecoration(hintText: 'Phone number'),
                keyboardType: TextInputType.phone,
                onChanged: (_) => _notify(),
              )),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline,
                    color: Colors.red),
                onPressed: () {
                  setState(() => _ctrls.removeAt(i));
                  _notify();
                },
              ),
            ],
          );
        }),
        TextButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Add Utility'),
          onPressed: () {
            setState(() =>
                _ctrls.add((TextEditingController(), TextEditingController())));
          },
        ),
      ],
    );
  }
}
