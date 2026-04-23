import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/floor_provider.dart';
import '../../providers/room_provider.dart';
import '../../providers/item_provider.dart';
import '../../providers/altitude_provider.dart';
import '../../shared/widgets/item_card_widget.dart';
import '../../shared/widgets/tag_chip.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final floorsAsync = ref.watch(floorsProvider);
    final roomsAsync = ref.watch(roomsProvider);
    final itemsAsync = ref.watch(itemsProvider);
    final recentAsync = ref.watch(recentItemsProvider);

    final floors = floorsAsync.valueOrNull ?? [];
    final rooms = roomsAsync.valueOrNull ?? [];
    final items = itemsAsync.valueOrNull ?? [];
    final recent = recentAsync.valueOrNull ?? [];

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.home, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
            const Text('HomeStock'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: () async {
          ref.invalidate(floorsProvider);
          ref.invalidate(roomsProvider);
          ref.invalidate(itemsProvider);
        },
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── You Are Here (hidden when altitude tracking is off) ──
                    const _YouAreHereCard(),
                    const _YouAreHereGap(),

                    // ── Summary Cards ─────────────────────────────
                    Row(
                      children: [
                        _SummaryCard(
                          label: 'Floors',
                          value: floors.length,
                          icon: Icons.domain,
                          color: const Color(0xFF00B14F),
                        ),
                        const SizedBox(width: 10),
                        _SummaryCard(
                          label: 'Rooms',
                          value: rooms.length,
                          icon: Icons.door_front_door,
                          color: const Color(0xFF0091EA),
                        ),
                        const SizedBox(width: 10),
                        _SummaryCard(
                          label: 'Items',
                          value: items.length,
                          icon: Icons.inventory_2,
                          color: const Color(0xFFFF6D00),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // ── Recently Added ────────────────────────────
                    const _SectionHeader(title: 'Recently Added'),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),

            // Horizontal scroll of recent items
            SliverToBoxAdapter(
              child: recent.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _EmptyHint(
                        icon: Icons.inventory_2_outlined,
                        message: 'No items yet. Tap + to add your first item.',
                      ),
                    )
                  : SizedBox(
                      height: 170,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: recent.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(width: 10),
                        itemBuilder: (context, i) =>
                            ItemCardWidget(item: recent[i], compact: true),
                      ),
                    ),
            ),

            // ── Quick-access Room Chips ───────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionHeader(title: 'Quick Access'),
                    const SizedBox(height: 10),
                    if (rooms.isEmpty)
                      _EmptyHint(
                        icon: Icons.door_front_door_outlined,
                        message:
                            'No rooms yet. Go to Floors to add rooms.',
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: rooms
                            .map(
                              (r) => GestureDetector(
                                onTap: () =>
                                    context.push('/room/${r.id}'),
                                child: TagChip(label: r.name),
                              ),
                            )
                            .toList(),
                      ),
                  ],
                ),
              ),
            ),

            const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
          ],
        ),
      ),
    );
  }
}

// ── Gap that disappears when the You-Are-Here card is hidden ──────────────

class _YouAreHereGap extends ConsumerWidget {
  const _YouAreHereGap();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(altitudeStatusProvider);
    if (status.kind == AltitudeStatusKind.disabled) return const SizedBox.shrink();
    return const SizedBox(height: 16);
  }
}

// ── You Are Here Card ──────────────────────────────────────────────────────

class _YouAreHereCard extends ConsumerWidget {
  const _YouAreHereCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(altitudeStatusProvider);

    // When the feature is turned off, hide the card entirely.
    if (status.kind == AltitudeStatusKind.disabled) {
      return const SizedBox.shrink();
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        gradient: status.isDetected
            ? const LinearGradient(
                colors: [Color(0xFF00B14F), Color(0xFF00963F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: status.isDetected ? null : AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: status.isDetected
                ? AppTheme.primary.withValues(alpha: 0.35)
                : const Color(0x0A000000),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: status.kind == AltitudeStatusKind.notCalibrated
              ? () => context.push('/settings')
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                _statusIcon(status),
                const SizedBox(width: 14),
                Expanded(child: _statusText(status)),
                if (status.altitudeMeters != null)
                  _AltitudePill(
                    altitude: status.altitudeMeters!,
                    light: status.isDetected,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusIcon(AltitudeStatus status) {
    switch (status.kind) {
      case AltitudeStatusKind.disabled:
        return _iconBox(Icons.sensors_off, Colors.grey[400]!, Colors.grey[100]!);
      case AltitudeStatusKind.checking:
      case AltitudeStatusKind.reading:
        return SizedBox(
          width: 36,
          height: 36,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppTheme.primary.withValues(alpha: 0.5),
          ),
        );
      case AltitudeStatusKind.noBarometer:
        return _iconBox(Icons.sensors_off, Colors.grey[400]!, Colors.grey[100]!);
      case AltitudeStatusKind.notCalibrated:
        return _iconBox(Icons.tune, AppTheme.primary, AppTheme.chipBg);
      case AltitudeStatusKind.floorDetected:
        return _iconBox(Icons.location_on, Colors.white, Colors.white.withValues(alpha: 0.2));
      case AltitudeStatusKind.betweenFloors:
        return _iconBox(Icons.vertical_align_center, Colors.orange[700]!, Colors.orange[50]!);
    }
  }

  Widget _iconBox(IconData icon, Color iconColor, Color bgColor) => Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: iconColor),
      );

  Widget _statusText(AltitudeStatus status) {
    switch (status.kind) {
      case AltitudeStatusKind.disabled:
        return const _StatusLabel(
          top: 'Floor detection off',
          bottom: 'Enable in Settings → Location Tracking',
          light: false,
        );
      case AltitudeStatusKind.checking:
        return const _StatusLabel(
          top: 'Detecting barometer…',
          bottom: 'Checking device sensors',
          light: false,
        );
      case AltitudeStatusKind.reading:
        return const _StatusLabel(
          top: 'Reading altitude…',
          bottom: 'Warming up barometer',
          light: false,
        );
      case AltitudeStatusKind.noBarometer:
        return const _StatusLabel(
          top: 'No barometer found',
          bottom: 'Altitude tracking unavailable',
          light: false,
        );
      case AltitudeStatusKind.notCalibrated:
        return const _StatusLabel(
          top: 'Floors not calibrated',
          bottom: 'Tap to set altitude in Settings →',
          light: false,
        );
      case AltitudeStatusKind.floorDetected:
        return _StatusLabel(
          top: 'You are on',
          bottom: status.floor!.name,
          boldBottom: true,
          light: true,
        );
      case AltitudeStatusKind.betweenFloors:
        return const _StatusLabel(
          top: 'Between floors',
          bottom: 'Not in any calibrated range',
          light: false,
        );
    }
  }
}

class _StatusLabel extends StatelessWidget {
  final String top;
  final String bottom;
  final bool boldBottom;
  final bool light;

  const _StatusLabel({
    required this.top,
    required this.bottom,
    this.boldBottom = false,
    required this.light,
  });

  @override
  Widget build(BuildContext context) {
    final topColor =
        light ? Colors.white.withValues(alpha: 0.8) : AppTheme.textSecondary;
    final bottomColor = light ? Colors.white : AppTheme.textPrimary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(top,
            style: TextStyle(fontSize: 12, color: topColor)),
        const SizedBox(height: 2),
        Text(
          bottom,
          style: TextStyle(
            fontSize: 15,
            fontWeight: boldBottom ? FontWeight.w800 : FontWeight.w600,
            color: bottomColor,
          ),
        ),
      ],
    );
  }
}

class _AltitudePill extends StatelessWidget {
  final double altitude;
  final bool light;
  const _AltitudePill({required this.altitude, required this.light});

  @override
  Widget build(BuildContext context) {
    final bg = light
        ? Colors.white.withValues(alpha: 0.2)
        : AppTheme.chipBg;
    final fg = light ? Colors.white : AppTheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        '${altitude.toStringAsFixed(1)} m',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

// ── Reusable sub-widgets ───────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 10),
            Text(
              '$value',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
                height: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                  fontSize: 12, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: AppTheme.textPrimary,
        letterSpacing: -0.3,
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyHint({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppTheme.textSecondary, size: 32),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
