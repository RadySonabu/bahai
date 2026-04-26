import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/item_provider.dart';
import '../providers/room_provider.dart';
import '../providers/floor_provider.dart';
import '../providers/user_provider.dart';
import '../providers/lending_provider.dart';
import '../providers/moving_provider.dart';
import '../providers/item_fields_provider.dart';
import '../providers/home_settings_provider.dart';
import '../services/home_screen_service.dart';

class HomeScreenNotifier extends AsyncNotifier<HomeScreenData> {
  @override
  Future<HomeScreenData> build() async {
    final items = ref.watch(itemsProvider).valueOrNull ?? [];
    final rooms = ref.watch(roomsProvider).valueOrNull ?? [];
    final floors = ref.watch(floorsProvider).valueOrNull ?? [];
    final users = ref.watch(usersProvider).valueOrNull ?? [];
    final lendings = ref.watch(lendingProvider).valueOrNull ?? [];
    final activeSession = ref.watch(movingSessionProvider).valueOrNull;
    final movingItems = ref.watch(movingItemsProvider).valueOrNull ?? [];
    final enabledFields = ref.watch(itemFieldsProvider);
    final quickActions = ref.watch(quickActionsProvider);
    final cardVisibility = ref.watch(cardVisibilityProvider);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Expiring within 30 days
    final expiringItems = items.where((i) {
      if (i.expiryDate == null) return false;
      final expiry = DateTime(i.expiryDate!.year, i.expiryDate!.month, i.expiryDate!.day);
      return expiry.difference(today).inDays <= 30;
    }).toList()
      ..sort((a, b) => a.expiryDate!.compareTo(b.expiryDate!));

    // Warranty expiring within 60 days
    final warrantyItems = items.where((i) {
      if (i.warrantyExpiryDate == null) return false;
      final d = DateTime(i.warrantyExpiryDate!.year, i.warrantyExpiryDate!.month, i.warrantyExpiryDate!.day);
      return d.difference(today).inDays <= 60;
    }).toList()
      ..sort((a, b) => a.warrantyExpiryDate!.compareTo(b.warrantyExpiryDate!));

    // Overdue lendings
    final overdueLeadings = lendings.where((l) =>
        !l.isReturned &&
        l.dueDate != null &&
        l.dueDate!.isBefore(today)).toList()
      ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));

    // Out of stock
    final outOfStockItems = items
        .where((i) => i.quantity != null && i.quantity == 0)
        .toList();

    // Low stock
    final lowStockItems = items.where((i) {
      if (i.quantity == null || i.quantity == 0) return false;
      if (i.minQuantityThreshold == null) return false;
      return i.quantity! <= i.minQuantityThreshold!;
    }).toList();

    // Recent items (last 5 by createdAt)
    final sortedByCreated = [...items]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final recentItems = sortedByCreated.take(5).toList();

    final insights = calculateInsights(items: items, rooms: rooms, floors: floors);
    final healthScore = calculateHealthScore(
      items: items,
      lendings: lendings,
      enabledFields: enabledFields,
    );

    return HomeScreenData(
      allItems: items,
      expiringItems: expiringItems,
      warrantyItems: warrantyItems,
      overdueLeadings: overdueLeadings,
      lowStockItems: lowStockItems,
      outOfStockItems: outOfStockItems,
      insights: insights,
      healthScore: healthScore,
      recentItems: recentItems,
      activeMovingSession: activeSession,
      movingItems: movingItems,
      rooms: rooms,
      floors: floors,
      quickActions: quickActions,
      cardVisibility: cardVisibility,
      totalItems: items.length,
      totalRooms: rooms.length,
      totalFloors: floors.length,
      totalUsers: users.length,
    );
  }
}

final homeScreenProvider =
    AsyncNotifierProvider<HomeScreenNotifier, HomeScreenData>(
        HomeScreenNotifier.new);
