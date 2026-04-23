import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/floor.dart';
import '../../providers/floor_provider.dart';
import '../../providers/altitude_provider.dart';
import '../../providers/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final floorsAsync = ref.watch(floorsProvider);
    final floors = floorsAsync.valueOrNull ?? [];
    final altitudeEnabled = ref.watch(altitudeEnabledProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Settings'),
        leading: const BackButton(),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          // ── Location Tracking ────────────────────────────────
          _SectionHeader('Location Tracking'),
          _Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: altitudeEnabled
                              ? AppTheme.chipBg
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.sensors,
                          size: 20,
                          color: altitudeEnabled
                              ? AppTheme.primary
                              : AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Floor Detection',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Uses barometer to detect which floor you\'re on. '
                              'Not all devices have a barometer.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Switch(
                        value: altitudeEnabled,
                        onChanged: (v) =>
                            ref.read(altitudeEnabledProvider.notifier).setEnabled(v),
                        activeThumbColor: AppTheme.primary,
                      ),
                    ],
                  ),
                ),
                if (!altitudeEnabled) ...[
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Floor detection is off. The "You are here" indicator '
                      'and floor highlights will be hidden.',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ── House Setup ─────────────────────────────────────
          _SectionHeader('House Setup'),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Number of floors counter
                const _RowLabel(
                  label: 'Number of Floors',
                  subtitle: 'Minimum 1 required',
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _CounterButton(
                      icon: Icons.remove,
                      onTap: floors.length <= 1
                          ? null
                          : () => ref
                              .read(floorsProvider.notifier)
                              .setFloorCount(floors.length - 1),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${floors.length}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    _CounterButton(
                      icon: Icons.add,
                      onTap: () => ref
                          .read(floorsProvider.notifier)
                          .setFloorCount(floors.length + 1),
                    ),
                  ],
                ),

                // Only show altitude calibration rows when tracking is on
                if (altitudeEnabled) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),

                  // Floor list with altitude calibration
                  const Text(
                    'Floors & Altitude Ranges',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Calibrate each floor so HomeStock knows which floor you\'re on.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (floors.isEmpty)
                    const Text(
                      'No floors yet.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    )
                  else
                    // Highest floor first (building order)
                    ...List<Floor>.from(floors)
                        .reversed
                        .map((floor) => _FloorAltitudeRow(floor: floor)),
                ],
              ],
            ),
          ),

          // ── Location Hierarchy ──────────────────────────────
          _SectionHeader('Location Hierarchy'),
          _Card(
            child: Column(
              children: [
                _HierarchyRow(name: 'Floor', order: 1, isActive: true, isLocked: true),
                const Divider(height: 1),
                _HierarchyRow(name: 'Room', order: 2, isActive: true, isLocked: true),
                const Divider(height: 1),
                _HierarchyRow(name: 'Furniture / Zone', order: 3, isActive: false, comingSoon: true),
                const Divider(height: 1),
                _HierarchyRow(name: 'Shelf / Drawer', order: 4, isActive: false, comingSoon: true),
              ],
            ),
          ),

          // ── Item Fields ─────────────────────────────────────
          _SectionHeader('Item Fields'),
          _Card(
            child: Column(
              children: [
                _FieldToggleRow(label: 'Quantity'),
                const Divider(height: 1),
                _FieldToggleRow(label: 'Estimated Value'),
                const Divider(height: 1),
                _FieldToggleRow(label: 'Purchase Date'),
                const Divider(height: 1),
                _FieldToggleRow(label: 'Serial Number'),
              ],
            ),
          ),

          // ── About ───────────────────────────────────────────
          _SectionHeader('About'),
          _Card(
            child: Column(
              children: [
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.chipBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.home, color: AppTheme.primary, size: 20),
                  ),
                  title: const Text(
                    AppConstants.appName,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Version ${AppConstants.version}',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 12),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.people_outline,
                        color: AppTheme.textSecondary, size: 20),
                  ),
                  title: const Text(
                    'Multi-user / Household Members',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary),
                  ),
                  subtitle: const Text(
                    'Manage who can view and edit your home inventory.',
                    style:
                        TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  trailing: _ComingSoonBadge(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ── Floor altitude row ─────────────────────────────────────────────────────

class _FloorAltitudeRow extends ConsumerWidget {
  final Floor floor;
  const _FloorAltitudeRow({required this.floor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final altAsync = ref.watch(smoothedAltitudeProvider);
    final currentAlt = altAsync.valueOrNull;
    final isCurrentFloor = currentAlt != null && floor.containsAltitude(currentAlt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isCurrentFloor
            ? AppTheme.primary.withValues(alpha: 0.06)
            : AppTheme.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isCurrentFloor ? AppTheme.primary.withValues(alpha: 0.3) : AppTheme.divider,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          leading: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isCurrentFloor ? AppTheme.primary : AppTheme.chipBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.domain,
              color: isCurrentFloor ? Colors.white : AppTheme.primary,
              size: 16,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  floor.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              if (isCurrentFloor)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: const Text(
                    'You are here',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          subtitle: Text(
            floor.isAltitudeCalibrated
                ? '${floor.altitudeMin!.toStringAsFixed(1)} m – ${floor.altitudeMax!.toStringAsFixed(1)} m'
                : 'Not calibrated',
            style: TextStyle(
              fontSize: 12,
              color: floor.isAltitudeCalibrated
                  ? AppTheme.textSecondary
                  : Colors.orange[700],
            ),
          ),
          children: [
            _AltitudeCalibrationPanel(
              floor: floor,
              currentAltitude: currentAlt,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Altitude calibration panel ─────────────────────────────────────────────

class _AltitudeCalibrationPanel extends ConsumerWidget {
  final Floor floor;
  final double? currentAltitude;

  const _AltitudeCalibrationPanel({
    required this.floor,
    required this.currentAltitude,
  });

  static const _toleranceMeters = 1.5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Live altitude readout
        if (currentAltitude != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.chipBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.sensors, color: AppTheme.primary, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Current altitude: ${currentAltitude!.toStringAsFixed(2)} m',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.sensors_off, color: Colors.grey[400], size: 16),
                const SizedBox(width: 6),
                Text(
                  'No barometer reading yet',
                  style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                ),
              ],
            ),
          ),

        const SizedBox(height: 10),

        // Calibrate at current altitude button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.my_location, size: 16),
            label: Text(floor.isAltitudeCalibrated
                ? 'Re-calibrate at current altitude'
                : 'Calibrate at current altitude'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 42),
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            onPressed: currentAltitude == null
                ? null
                : () => _calibrateAtCurrent(context, ref, currentAltitude!),
          ),
        ),

        const SizedBox(height: 6),

        // Manual edit button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Set range manually'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 42),
              foregroundColor: AppTheme.primary,
              side: const BorderSide(color: AppTheme.primary),
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            onPressed: () => _showManualDialog(context, ref),
          ),
        ),

        if (floor.isAltitudeCalibrated) ...[
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              icon: Icon(Icons.clear, size: 16, color: Colors.red[400]),
              label: Text('Clear calibration',
                  style: TextStyle(color: Colors.red[400], fontSize: 13)),
              onPressed: () => _clearCalibration(ref),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _calibrateAtCurrent(
    BuildContext context, WidgetRef ref, double alt) async {
    floor
      ..altitudeMin = alt - _toleranceMeters
      ..altitudeMax = alt + _toleranceMeters;
    await ref.read(floorsProvider.notifier).saveFloor(floor);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${floor.name} calibrated: '
            '${floor.altitudeMin!.toStringAsFixed(1)} – '
            '${floor.altitudeMax!.toStringAsFixed(1)} m',
          ),
        ),
      );
    }
  }

  Future<void> _showManualDialog(BuildContext context, WidgetRef ref) async {
    final minCtrl = TextEditingController(
        text: floor.altitudeMin?.toStringAsFixed(1) ?? '');
    final maxCtrl = TextEditingController(
        text: floor.altitudeMax?.toStringAsFixed(1) ?? '');

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${floor.name} — Altitude Range'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (currentAltitude != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Current reading: ${currentAltitude!.toStringAsFixed(2)} m',
                  style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13),
                ),
              ),
            TextField(
              controller: minCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Min altitude (m)',
                hintText: 'e.g. 0.0',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: maxCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Max altitude (m)',
                hintText: 'e.g. 3.0',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final minVal = double.tryParse(minCtrl.text.trim());
              final maxVal = double.tryParse(maxCtrl.text.trim());
              if (minVal != null && maxVal != null && minVal < maxVal) {
                floor
                  ..altitudeMin = minVal
                  ..altitudeMax = maxVal;
                await ref.read(floorsProvider.notifier).saveFloor(floor);
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Save',
                style: TextStyle(color: AppTheme.primary)),
          ),
        ],
      ),
    );
  }

  Future<void> _clearCalibration(WidgetRef ref) async {
    floor
      ..altitudeMin = null
      ..altitudeMax = null;
    await ref.read(floorsProvider.notifier).saveFloor(floor);
  }
}

// ── Shared sub-widgets ─────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppTheme.textSecondary,
            letterSpacing: 0.8,
          ),
        ),
      );
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      );
}

class _RowLabel extends StatelessWidget {
  final String label;
  final String? subtitle;
  const _RowLabel({required this.label, this.subtitle});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppTheme.textPrimary)),
          if (subtitle != null)
            Text(subtitle!,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary)),
        ],
      );
}

class _CounterButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _CounterButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: enabled ? AppTheme.primary : Colors.grey[200],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon,
            color: enabled ? Colors.white : Colors.grey[400], size: 20),
      ),
    );
  }
}

class _HierarchyRow extends StatelessWidget {
  final String name;
  final int order;
  final bool isActive;
  final bool isLocked;
  final bool comingSoon;

  const _HierarchyRow({
    required this.name,
    required this.order,
    required this.isActive,
    this.isLocked = false,
    this.comingSoon = false,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isActive ? AppTheme.chipBg : Colors.grey[100],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text('$order',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isActive
                            ? AppTheme.primary
                            : AppTheme.textSecondary)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(name,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: isActive
                          ? AppTheme.textPrimary
                          : AppTheme.textSecondary)),
            ),
            if (comingSoon)
              _ComingSoonBadge()
            else if (isLocked)
              const Icon(Icons.lock_outline,
                  size: 16, color: AppTheme.textSecondary)
            else
              Switch(
                  value: isActive,
                  onChanged: null,
                  activeThumbColor: AppTheme.primary),
          ],
        ),
      );
}

class _FieldToggleRow extends StatelessWidget {
  final String label;
  const _FieldToggleRow({required this.label});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppTheme.textSecondary)),
            ),
            _ComingSoonBadge(),
          ],
        ),
      );
}

class _ComingSoonBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.amber[50],
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: Colors.amber[300]!),
        ),
        child: Text(
          'Coming Soon',
          style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.amber[700]),
        ),
      );
}
