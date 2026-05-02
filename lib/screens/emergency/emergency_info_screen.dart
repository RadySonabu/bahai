import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/emergency_info.dart';
import '../../data/models/user.dart';
import '../../providers/emergency_provider.dart';
import '../../providers/user_provider.dart';

class EmergencyInfoScreen extends ConsumerWidget {
  const EmergencyInfoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infoAsync = ref.watch(emergencyInfoProvider);
    final profilesAsync = ref.watch(memberProfilesProvider);
    final users = ref.watch(usersProvider).valueOrNull ?? [];
    final activeUser = ref.watch(activeUserProvider);
    final isAdmin = activeUser?.role == UserRole.admin;

    final info = infoAsync.valueOrNull;
    final profiles = profilesAsync.valueOrNull ?? [];

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Emergency Info'),
        // Red accent via the title bar
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.red, width: 3)),
          ),
        ),
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/emergency/edit-household'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Quick Call Buttons ──────────────────────────────
          _QuickCallGrid(info: info),
          const SizedBox(height: 20),

          // ── Household Info Card ─────────────────────────────
          _HouseholdCard(info: info, isAdmin: isAdmin),
          const SizedBox(height: 20),

          // ── Family Members ──────────────────────────────────
          const Text(
            'Family Members',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 12),
          if (users.isEmpty)
            const Text('No members yet',
                style: TextStyle(color: AppTheme.textSecondary))
          else
            SizedBox(
              height: 80,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: users.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (ctx, i) {
                  final user = users[i];
                  final profile = profiles
                      .where((p) => p.userId == user.id)
                      .firstOrNull;
                  return _MemberAvatar(
                    user: user,
                    profile: profile,
                    onTap: () => _showMemberSheet(
                      ctx,
                      ref,
                      user,
                      profile,
                      activeUser,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  void _showMemberSheet(
    BuildContext context,
    WidgetRef ref,
    User user,
    MemberEmergencyProfile? profile,
    User? activeUser,
  ) {
    final canEdit = activeUser?.role == UserRole.admin ||
        activeUser?.id == user.id;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        builder: (_, ctrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2))),
            Expanded(
              child: ListView(
                controller: ctrl,
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          user.name,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (canEdit)
                        TextButton.icon(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit'),
                          onPressed: () {
                            Navigator.pop(context);
                            context.push(
                                '/emergency/edit-member/${user.id}');
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (profile == null) ...[
                    const Text(
                      'No emergency profile set up.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    if (canEdit)
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          context.push(
                              '/emergency/edit-member/${user.id}');
                        },
                        child: const Text('Set Up Profile'),
                      ),
                  ] else ...[
                    // Blood type
                    if (profile.bloodType != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          profile.bloodType!,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    // Allergies
                    _ProfileSection(
                      label: 'Allergies',
                      items: profile.allergies,
                      chipColor: Colors.red,
                    ),
                    _ProfileSection(
                      label: 'Medical Conditions',
                      items: profile.medicalConditions,
                      chipColor: Colors.amber,
                    ),
                    _ProfileSection(
                      label: 'Medications',
                      items: profile.currentMedications,
                      chipColor: Colors.blue,
                    ),
                    // Emergency contacts
                    if (profile.emergencyContactName != null) ...[
                      const _SectionHeader('Emergency Contact 1'),
                      _ContactRow(
                        name: profile.emergencyContactName!,
                        relation:
                            profile.emergencyContactRelation,
                        phone: profile.emergencyContactPhone,
                      ),
                    ],
                    if (profile.emergencyContactName2 != null) ...[
                      const _SectionHeader('Emergency Contact 2'),
                      _ContactRow(
                        name: profile.emergencyContactName2!,
                        relation:
                            profile.emergencyContactRelation2,
                        phone: profile.emergencyContactPhone2,
                      ),
                    ],
                    // Doctor
                    if (profile.doctorName != null) ...[
                      const _SectionHeader('Doctor'),
                      _ContactRow(
                        name: profile.doctorName!,
                        phone: profile.doctorPhone,
                      ),
                    ],
                    if (profile.insuranceId != null)
                      _InfoRow(
                          label: 'Insurance ID',
                          value: profile.insuranceId!),
                    if (profile.specialNotes != null &&
                        profile.specialNotes!.isNotEmpty)
                      _InfoRow(
                          label: 'Notes',
                          value: profile.specialNotes!),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Quick Call Grid ────────────────────────────────────────────────────────

class _QuickCallGrid extends StatelessWidget {
  final HouseholdEmergencyInfo? info;
  const _QuickCallGrid({required this.info});

  @override
  Widget build(BuildContext context) {
    final buttons = [
      _CallButton(
        icon: Icons.sos,
        label: 'Emergency',
        phone: info?.emergencyNumber,
        color: Colors.red,
      ),
      _CallButton(
        icon: Icons.local_hospital_outlined,
        label: 'Hospital',
        phone: info?.nearestHospitalPhone,
        color: Colors.blue,
      ),
      _CallButton(
        icon: Icons.local_police_outlined,
        label: 'Police',
        phone: info?.nearestPolicePhone,
        color: Colors.indigo,
      ),
      _CallButton(
        icon: Icons.local_fire_department_outlined,
        label: 'Fire',
        phone: info?.nearestFirePhone,
        color: Colors.orange,
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.8,
      children: buttons,
    );
  }
}

class _CallButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? phone;
  final Color color;
  const _CallButton(
      {required this.icon,
      required this.label,
      required this.phone,
      required this.color});

  @override
  Widget build(BuildContext context) {
    final hasPhone = phone != null && phone!.isNotEmpty;
    return GestureDetector(
      onTap: hasPhone ? () => _call(phone!) : null,
      child: Container(
        decoration: BoxDecoration(
          color: hasPhone
              ? color.withValues(alpha: 0.1)
              : Colors.grey.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: hasPhone
                  ? color.withValues(alpha: 0.4)
                  : Colors.grey.withValues(alpha: 0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 28, color: hasPhone ? color : Colors.grey),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: hasPhone ? color : Colors.grey)),
            Text(
              hasPhone ? phone! : 'Not set',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: hasPhone ? FontWeight.w800 : FontWeight.normal,
                  color: hasPhone ? color : Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  void _call(String phone) {
    launchUrl(Uri.parse('tel:$phone'));
  }
}

// ── Household Info Card ────────────────────────────────────────────────────

class _HouseholdCard extends StatelessWidget {
  final HouseholdEmergencyInfo? info;
  final bool isAdmin;
  const _HouseholdCard({required this.info, required this.isAdmin});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 8,
                offset: Offset(0, 2))
          ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Household Info',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          if (info == null || !info!.isMinimallyFilled)
            const Text('Address not set',
                style: TextStyle(color: AppTheme.textSecondary))
          else ...[
            // Address (large, copyable)
            GestureDetector(
              onLongPress: () {
                Clipboard.setData(ClipboardData(text: info!.homeAddress));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Address copied'),
                      behavior: SnackBarBehavior.floating),
                );
              },
              child: Row(
                children: [
                  const Icon(Icons.home_outlined,
                      size: 18, color: AppTheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(info!.homeAddress,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700))),
                ],
              ),
            ),
            // Insurance
            if (info!.insuranceProvider != null) ...[
              const SizedBox(height: 8),
              _InfoRow(
                  label: 'Insurance',
                  value:
                      '${info!.insuranceProvider} · ${info!.insurancePolicyNumber ?? ""}'),
            ],
            // Utility numbers
            if (info!.utilityEmergencyNumbers.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Utility Contacts',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary)),
              const SizedBox(height: 6),
              ...info!.utilityEmergencyNumbers.entries.map((e) =>
                  GestureDetector(
                    onTap: () => launchUrl(Uri.parse('tel:${e.value}')),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(children: [
                        Text('${e.key}: ',
                            style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 13)),
                        Text(e.value,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary)),
                      ]),
                    ),
                  )),
            ],
            // Notes
            if (info!.additionalNotes != null &&
                info!.additionalNotes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(info!.additionalNotes!,
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13)),
            ],
          ],
        ],
      ),
    );
  }
}

// ── Member Avatar ──────────────────────────────────────────────────────────

class _MemberAvatar extends StatelessWidget {
  final User user;
  final MemberEmergencyProfile? profile;
  final VoidCallback onTap;
  const _MemberAvatar(
      {required this.user, required this.profile, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = Color(
        int.tryParse(user.avatarColor.replaceFirst('#', '0xFF')) ??
            0xFF4CAF50);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color,
                child: Text(
                  user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                  style: const TextStyle(
                      fontSize: 20,
                      color: Colors.white,
                      fontWeight: FontWeight.w700),
                ),
              ),
              if (profile?.bloodType != null)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      profile!.bloodType!,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(user.name.split(' ').first,
              style: const TextStyle(
                  fontSize: 11, color: AppTheme.textPrimary)),
        ],
      ),
    );
  }
}

// ── Helpers ────────────────────────────────────────────────────────────────

class _ProfileSection extends StatelessWidget {
  final String label;
  final List<String> items;
  final Color chipColor;
  const _ProfileSection(
      {required this.label,
      required this.items,
      required this.chipColor});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: items
                .map((item) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: chipColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                            color: chipColor.withValues(alpha: 0.4)),
                      ),
                      child: Text(item,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: chipColor)),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Text(title,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary)),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final String name;
  final String? relation;
  final String? phone;
  const _ContactRow({required this.name, this.relation, this.phone});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const Icon(Icons.person_outline,
              size: 18, color: AppTheme.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    name +
                        (relation != null ? ' ($relation)' : ''),
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700)),
                if (phone != null)
                  GestureDetector(
                    onTap: () => launchUrl(Uri.parse('tel:$phone')),
                    child: Text(phone!,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primary)),
                  ),
              ],
            ),
          ),
          if (phone != null)
            IconButton(
              icon: const Icon(Icons.phone,
                  color: AppTheme.primary, size: 20),
              onPressed: () => launchUrl(Uri.parse('tel:$phone')),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 13, color: AppTheme.textSecondary)),
          ),
          Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary))),
        ],
      ),
    );
  }
}
