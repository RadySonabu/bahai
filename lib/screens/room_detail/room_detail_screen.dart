import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/room.dart';
import '../../providers/room_provider.dart';
import '../../providers/item_provider.dart';
import '../../providers/floor_provider.dart';
import '../../shared/widgets/item_card_widget.dart';

class RoomDetailScreen extends ConsumerStatefulWidget {
  final String roomId;
  const RoomDetailScreen({super.key, required this.roomId});

  @override
  ConsumerState<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends ConsumerState<RoomDetailScreen> {
  String _filterTag = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final roomsAsync = ref.watch(roomsProvider);
    final floorsAsync = ref.watch(floorsProvider);
    final itemsValue = ref.watch(itemsByRoomProvider(widget.roomId));

    final rooms = roomsAsync.valueOrNull ?? [];
    final floors = floorsAsync.valueOrNull ?? [];

    Room? room;
    try {
      room = rooms.firstWhere((r) => r.id == widget.roomId);
    } catch (_) {}

    final floorName = room == null
        ? ''
        : () {
            try {
              return floors.firstWhere((f) => f.id == room!.floorId).name;
            } catch (_) {
              return '';
            }
          }();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(room?.name ?? 'Room'),
            if (floorName.isNotEmpty)
              Text(
                floorName,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppTheme.textSecondary,
                ),
              ),
          ],
        ),
        leading: const BackButton(),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'room_fab',
        onPressed: () => context.push(
          '/item/add?roomId=${widget.roomId}&floorId=${room?.floorId ?? ''}',
        ),
        child: const Icon(Icons.add),
      ),
      body: itemsValue.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (allItems) {
          // Collect unique tags
          final allTags = <String>{};
          for (final item in allItems) {
            allTags.addAll(item.tags);
          }

          // Apply filter
          final filtered = _filterTag.isEmpty
              ? allItems
              : allItems
                  .where((i) => i.tags.contains(_filterTag))
                  .toList();

          return Column(
            children: [
              // ── Search + Tag Filter ──────────────────────────
              Container(
                color: AppTheme.surface,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: 'Search in ${room?.name ?? 'room'}…',
                        prefixIcon: const Icon(Icons.search,
                            color: AppTheme.textSecondary, size: 20),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    if (allTags.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 32,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _filterTag = ''),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: _filterTag.isEmpty
                                      ? AppTheme.primary
                                      : AppTheme.chipBg,
                                  borderRadius: BorderRadius.circular(100),
                                ),
                                child: Text(
                                  'All',
                                  style: TextStyle(
                                    color: _filterTag.isEmpty
                                        ? Colors.white
                                        : AppTheme.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            ...allTags.map(
                              (tag) => Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: GestureDetector(
                                  onTap: () => setState(
                                      () => _filterTag =
                                          _filterTag == tag ? '' : tag),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: _filterTag == tag
                                          ? AppTheme.primary
                                          : AppTheme.chipBg,
                                      borderRadius:
                                          BorderRadius.circular(100),
                                    ),
                                    child: Text(
                                      tag,
                                      style: TextStyle(
                                        color: _filterTag == tag
                                            ? Colors.white
                                            : AppTheme.primary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // ── Items List ───────────────────────────────────
              Expanded(
                child: _buildList(filtered),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildList(List items) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final displayed = query.isEmpty
        ? items
        : items
            .where((i) => i.name.toLowerCase().contains(query))
            .toList();

    if (displayed.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inventory_2_outlined,
                size: 48, color: AppTheme.textSecondary),
            const SizedBox(height: 12),
            Text(
              items.isEmpty ? 'No items yet' : 'No results',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary),
            ),
            if (items.isEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Tap + to add your first item',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      itemCount: displayed.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, i) => ItemCardWidget(item: displayed[i]),
    );
  }
}
