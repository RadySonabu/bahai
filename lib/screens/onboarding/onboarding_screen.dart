import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/floor.dart';
import '../../data/models/hierarchy_level.dart';
import '../../data/models/user.dart';
import '../../data/seed_data.dart';
import '../../providers/user_provider.dart';
import '../../shared/widgets/avatar_chip.dart';

const _avatarColors = [
  '#E53935',
  '#8E24AA',
  '#1E88E5',
  '#00ACC1',
  '#43A047',
  '#F4511E',
  '#6D4C41',
  '#546E7A',
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  // Step 2
  final _nameCtrl = TextEditingController();
  String _selectedColor = _avatarColors[0];

  // Step 3
  int _floorCount = 1;

  // Step 4
  List<TextEditingController> _floorNameCtrls = [
    TextEditingController(text: 'Ground Floor'),
  ];

  bool _saving = false;

  static const _uuid = Uuid();

  @override
  void dispose() {
    _pageController.dispose();
    _nameCtrl.dispose();
    for (final c in _floorNameCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _goNext() {
    if (_currentPage < 4) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  void _goPrev() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  void _updateFloorCount(int count) {
    if (count < 1 || count > 10) return;
    final old = List<TextEditingController>.from(_floorNameCtrls);
    if (count > old.length) {
      for (int i = old.length; i < count; i++) {
        old.add(TextEditingController(text: 'Floor ${i + 1}'));
      }
    } else {
      for (int i = count; i < old.length; i++) {
        old[i].dispose();
      }
      old.removeRange(count, old.length);
    }
    setState(() {
      _floorCount = count;
      _floorNameCtrls = old;
    });
  }

  Future<void> _complete() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final now = DateTime.now();
      final adminId = _uuid.v4();
      final adminName = _nameCtrl.text.trim().isEmpty
          ? 'Me'
          : _nameCtrl.text.trim();

      // Create admin user
      final admin = User(
        id: adminId,
        name: adminName,
        createdAt: now,
        avatarColor: _selectedColor,
        roleIndex: UserRole.admin.index,
      );
      final usersBox = Hive.box<User>(AppConstants.usersBox);
      await usersBox.put(admin.id, admin);

      // Set current user
      final settingsBox = Hive.box(AppConstants.settingsBox);
      await settingsBox.put(AppConstants.currentUserIdKey, adminId);

      // Create floors from names
      final floorBox = Hive.box<Floor>(AppConstants.floorsBox);
      final List<String> floorIds = [];
      for (int i = 0; i < _floorNameCtrls.length; i++) {
        final name = _floorNameCtrls[i].text.trim().isEmpty
            ? 'Floor ${i + 1}'
            : _floorNameCtrls[i].text.trim();
        final floorId = _uuid.v4();
        floorIds.add(floorId);
        final floor = Floor(
          id: floorId,
          name: name,
          order: i + 1,
          createdAt: now,
        );
        await floorBox.put(floor.id, floor);
      }

      // Seed hierarchy levels if needed
      final hierarchyBox =
          Hive.box<HierarchyLevel>(AppConstants.hierarchyBox);
      if (hierarchyBox.isEmpty) {
        final levels = [
          HierarchyLevel(
              id: 'level_floor',
              name: 'Floor',
              order: 1,
              isActive: true,
              isLocked: true),
          HierarchyLevel(
              id: 'level_room',
              name: 'Room',
              order: 2,
              isActive: true,
              isLocked: true),
          HierarchyLevel(
              id: 'level_zone',
              name: 'Furniture / Zone',
              order: 3,
              isActive: false,
              isLocked: false),
          HierarchyLevel(
              id: 'level_shelf',
              name: 'Shelf / Drawer',
              order: 4,
              isActive: false,
              isLocked: false),
        ];
        for (final l in levels) {
          await hierarchyBox.put(l.id, l);
        }
      }

      // Seed rooms, items, and sample member using SeedData
      await SeedData.seedAfterOnboarding(
        adminId: adminId,
        adminName: adminName,
        adminColor: _selectedColor,
        floorIds: floorIds,
      );

      // Mark onboarding complete
      await settingsBox.put(AppConstants.onboardingCompleteKey, true);
      await settingsBox.put(AppConstants.seedDataKey, true);

      // Refresh user provider
      ref.invalidate(usersProvider);

      if (mounted) context.go('/');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error completing setup: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                children: List.generate(5, (i) {
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(right: i < 4 ? 4 : 0),
                      decoration: BoxDecoration(
                        color: i <= _currentPage
                            ? AppTheme.primary
                            : const Color(0xFFE0E0E0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 8),
            // Back button row
            if (_currentPage > 0)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: _goPrev,
                  icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                ),
              )
            else
              const SizedBox(height: 40),

            // Pages
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: [
                  _WelcomePage(onNext: _goNext),
                  _NamePage(
                    nameCtrl: _nameCtrl,
                    selectedColor: _selectedColor,
                    onColorSelected: (c) =>
                        setState(() => _selectedColor = c),
                    onNext: () {
                      if (_nameCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Please enter your name')),
                        );
                        return;
                      }
                      _goNext();
                    },
                  ),
                  _FloorCountPage(
                    count: _floorCount,
                    onDecrement: () => _updateFloorCount(_floorCount - 1),
                    onIncrement: () => _updateFloorCount(_floorCount + 1),
                    onNext: _goNext,
                  ),
                  _FloorNamesPage(
                    controllers: _floorNameCtrls,
                    onNext: _goNext,
                  ),
                  _DonePage(
                    saving: _saving,
                    onComplete: _complete,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Step 1: Welcome ────────────────────────────────────────────────────────

class _WelcomePage extends StatelessWidget {
  final VoidCallback onNext;
  const _WelcomePage({required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.home, color: Colors.white, size: 56),
          ),
          const SizedBox(height: 32),
          const Text(
            'HomeStock',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Your home, organized.',
            style: TextStyle(
              fontSize: 18,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 48),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onNext,
              child: const Text('Get Started'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Step 2: Name & Avatar ──────────────────────────────────────────────────

class _NamePage extends StatelessWidget {
  final TextEditingController nameCtrl;
  final String selectedColor;
  final ValueChanged<String> onColorSelected;
  final VoidCallback onNext;

  const _NamePage({
    required this.nameCtrl,
    required this.selectedColor,
    required this.onColorSelected,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "What's your name?",
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'This will be your profile in HomeStock.',
            style: TextStyle(fontSize: 15, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Your name'),
            autofocus: true,
          ),
          const SizedBox(height: 24),
          const Text(
            'Pick your avatar color',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _avatarColors.map((c) {
              final isSelected = c == selectedColor;
              return GestureDetector(
                onTap: () => onColorSelected(c),
                child: _ColorSwatch(colorHex: c, selected: isSelected),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          // Avatar preview
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: nameCtrl,
            builder: (ctx, value, child) {
              return Row(
                children: [
                  AvatarChip(
                    name: value.text.isEmpty ? '?' : value.text,
                    colorHex: selectedColor,
                    small: false,
                    selected: false,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    value.text.isEmpty ? 'Your name' : value.text,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              );
            },
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onNext,
              child: const Text('Continue'),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  final String colorHex;
  final bool selected;
  const _ColorSwatch({required this.colorHex, required this.selected});

  Color _parse(String hex) {
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: _parse(colorHex),
        shape: BoxShape.circle,
        border: selected
            ? Border.all(color: AppTheme.primary, width: 3)
            : Border.all(color: Colors.transparent, width: 3),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: _parse(colorHex).withValues(alpha: 0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                )
              ]
            : null,
      ),
      child: selected
          ? const Icon(Icons.check, color: Colors.white, size: 20)
          : null,
    );
  }
}

// ── Step 3: Floor Count ────────────────────────────────────────────────────

class _FloorCountPage extends StatelessWidget {
  final int count;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onNext;

  const _FloorCountPage({
    required this.count,
    required this.onDecrement,
    required this.onIncrement,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How many floors?',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'You can change this later in Settings.',
            style: TextStyle(fontSize: 15, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 48),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StepperBtn(
                  icon: Icons.remove,
                  enabled: count > 1,
                  onTap: onDecrement,
                ),
                const SizedBox(width: 32),
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(width: 32),
                _StepperBtn(
                  icon: Icons.add,
                  enabled: count < 10,
                  onTap: onIncrement,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'floors',
              style: TextStyle(fontSize: 18, color: AppTheme.textSecondary),
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onNext,
              child: const Text('Continue'),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _StepperBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _StepperBtn({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: enabled ? AppTheme.primary : Colors.grey[200],
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          icon,
          color: enabled ? Colors.white : Colors.grey[400],
          size: 28,
        ),
      ),
    );
  }
}

// ── Step 4: Floor Names ────────────────────────────────────────────────────

class _FloorNamesPage extends StatelessWidget {
  final List<TextEditingController> controllers;
  final VoidCallback onNext;

  const _FloorNamesPage({
    required this.controllers,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Name your floors',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Give each floor a meaningful name.',
            style: TextStyle(fontSize: 15, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ListView.separated(
              itemCount: controllers.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (_, i) => Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppTheme.chipBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: controllers[i],
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        hintText: 'Floor ${i + 1} name',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onNext,
              child: const Text('Continue'),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ── Step 5: Done ───────────────────────────────────────────────────────────

class _DonePage extends StatelessWidget {
  final bool saving;
  final VoidCallback onComplete;

  const _DonePage({required this.saving, required this.onComplete});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            '🎉',
            style: TextStyle(fontSize: 72),
          ),
          const SizedBox(height: 24),
          const Text(
            "You're all set!",
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'HomeStock is ready. Start tracking your home inventory.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 48),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: saving ? null : onComplete,
              child: saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Start Exploring'),
            ),
          ),
        ],
      ),
    );
  }
}
