import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/item.dart';
import '../../providers/search_provider.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final findMode = ref.watch(findModeProvider);
    final query = ref.watch(searchQueryProvider);

    final results = findMode
        ? null
        : ref.watch(searchResultsProvider);
    final findResults = findMode ? ref.watch(findResultsProvider) : null;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Search'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(108),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                // Search input
                TextField(
                  controller: _ctrl,
                  autofocus: false,
                  decoration: InputDecoration(
                    hintText: findMode
                        ? 'Where\'s my…?'
                        : 'Search items by name or tag…',
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppTheme.textSecondary,
                      size: 20,
                    ),
                    suffixIcon: query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _ctrl.clear();
                              ref.read(searchQueryProvider.notifier).state =
                                  '';
                            },
                          )
                        : null,
                  ),
                  onChanged: (v) =>
                      ref.read(searchQueryProvider.notifier).state = v,
                ),
                const SizedBox(height: 10),
                // Find mode toggle
                GestureDetector(
                  onTap: () {
                    ref.read(findModeProvider.notifier).state = !findMode;
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: findMode
                          ? AppTheme.primary.withValues(alpha: 0.12)
                          : AppTheme.chipBg,
                      borderRadius: BorderRadius.circular(100),
                      border: findMode
                          ? Border.all(
                              color:
                                  AppTheme.primary.withValues(alpha: 0.4))
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: findMode
                              ? AppTheme.primary
                              : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Find Item Mode',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: findMode
                                ? AppTheme.primary
                                : AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 150),
                          child: Icon(
                            findMode
                                ? Icons.toggle_on
                                : Icons.toggle_off_outlined,
                            key: ValueKey(findMode),
                            size: 20,
                            color: findMode
                                ? AppTheme.primary
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: query.isEmpty
          ? _buildEmptyState(findMode)
          : findMode
              ? _buildFindResults(findResults ?? [], query)
              : (results?.isEmpty ?? true)
                  ? _buildNoResults(query)
                  : _buildResults(results!, query),
    );
  }

  Widget _buildEmptyState(bool findMode) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            findMode ? Icons.location_searching : Icons.search,
            size: 72,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            findMode ? 'Where\'s my item?' : 'Search your home',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            findMode
                ? 'Type to find where an item was last seen.'
                : 'Find items by name or tag\nacross all floors and rooms.',
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResults(String query) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 56, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'No results for "$query"',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Try a different name or tag.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ── Standard results ───────────────────────────────────────

  Widget _buildResults(List<FloorSearchGroup> results, String query) {
    final totalItems = results.fold<int>(
      0,
      (sum, g) => sum + g.rooms.fold(0, (s, r) => s + r.items.length),
    );

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: results.length + 1,
      itemBuilder: (_, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '$totalItems result${totalItems == 1 ? '' : 's'} for "$query"',
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 13),
            ),
          );
        }

        final group = results[index - 1];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Row(
                children: [
                  const Icon(Icons.domain,
                      color: AppTheme.primary, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    group.floor.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            ...group.rooms.map((roomGroup) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () =>
                          context.push('/room/${roomGroup.room.id}'),
                      child: Padding(
                        padding:
                            const EdgeInsets.only(left: 22, bottom: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.door_front_door_outlined,
                                color: AppTheme.textSecondary, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              roomGroup.room.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right,
                                size: 14,
                                color: AppTheme.textSecondary),
                          ],
                        ),
                      ),
                    ),
                    ...roomGroup.items.map(
                      (item) => Padding(
                        padding:
                            const EdgeInsets.only(left: 22, bottom: 8),
                        child: _SearchResultCard(
                            item: item, query: query),
                      ),
                    ),
                  ],
                )),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  // ── Find mode results ─────────────────────────────────────

  Widget _buildFindResults(List<FindResult> results, String query) {
    if (results.isEmpty) return _buildNoResults(query);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: results.length + 1,
      itemBuilder: (_, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '${results.length} item${results.length == 1 ? '' : 's'} found  •  sorted by last seen',
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 13),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _FindResultCard(result: results[index - 1], query: query),
        );
      },
    );
  }
}

// ── Standard result card ─────────────────────────────────────────────────────

class _SearchResultCard extends StatelessWidget {
  final Item item;
  final String query;

  const _SearchResultCard({required this.item, required this.query});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/item/${item.id}'),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.inventory_2_outlined,
                size: 20, color: AppTheme.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HighlightText(text: item.name, query: query),
                  if (item.tags.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      children: item.tags
                          .map((t) => _TagHighlight(tag: t, query: query))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                size: 18, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }
}

// ── Find mode result card ────────────────────────────────────────────────────

class _FindResultCard extends StatelessWidget {
  final FindResult result;
  final String query;

  const _FindResultCard({required this.result, required this.query});

  @override
  Widget build(BuildContext context) {
    final item = result.item;
    final floor = result.floor;
    final room = result.room;

    return GestureDetector(
      onTap: () => context.push('/item/${item.id}'),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Location icon
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.location_on,
                  color: AppTheme.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HighlightText(text: item.name, query: query),
                  const SizedBox(height: 4),
                  // Prominent floor › room label
                  if (floor != null || room != null)
                    Text(
                      '${floor?.name ?? '?'} › ${room?.name ?? '?'}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    'Last updated ${_relTime(item.updatedAt)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                size: 18, color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }

  String _relTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}';
  }
}

// ── Text helpers ─────────────────────────────────────────────────────────────

class _HighlightText extends StatelessWidget {
  final String text;
  final String query;

  const _HighlightText({required this.text, required this.query});

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) {
      return Text(
        text,
        style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppTheme.textPrimary),
      );
    }

    final lower = text.toLowerCase();
    final q = query.toLowerCase();
    final idx = lower.indexOf(q);

    if (idx < 0) {
      return Text(
        text,
        style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppTheme.textPrimary),
      );
    }

    return RichText(
      text: TextSpan(
        style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppTheme.textPrimary),
        children: [
          if (idx > 0) TextSpan(text: text.substring(0, idx)),
          TextSpan(
            text: text.substring(idx, idx + q.length),
            style: const TextStyle(
              color: AppTheme.primary,
              backgroundColor: Color(0xFFE8F8EF),
            ),
          ),
          if (idx + q.length < text.length)
            TextSpan(text: text.substring(idx + q.length)),
        ],
      ),
    );
  }
}

class _TagHighlight extends StatelessWidget {
  final String tag;
  final String query;

  const _TagHighlight({required this.tag, required this.query});

  @override
  Widget build(BuildContext context) {
    final isMatch = tag.toLowerCase().contains(query.toLowerCase());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isMatch
            ? AppTheme.primary.withValues(alpha: 0.15)
            : AppTheme.chipBg,
        borderRadius: BorderRadius.circular(100),
        border: isMatch
            ? Border.all(color: AppTheme.primary.withValues(alpha: 0.4))
            : null,
      ),
      child: Text(
        tag,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isMatch
              ? AppTheme.primary
              : AppTheme.primary.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}
