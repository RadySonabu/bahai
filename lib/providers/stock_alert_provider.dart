import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/stock_alert.dart';
import 'item_provider.dart';
import 'room_provider.dart';
import 'floor_provider.dart';

/// Derives a live list of [StockAlert]s from [itemsProvider].
///
/// Only includes items with quantity tracking enabled (quantity != null) that
/// are either out of stock or at/below their minimum threshold.
final stockAlertsProvider = Provider<List<StockAlert>>((ref) {
  final items = ref.watch(itemsProvider).valueOrNull ?? [];
  final rooms = ref.watch(roomsProvider).valueOrNull ?? [];
  final floors = ref.watch(floorsProvider).valueOrNull ?? [];

  final alerts = <StockAlert>[];

  for (final item in items) {
    if (item.quantity == null) continue;

    final isOut = item.quantity! == 0;
    final isLow = !isOut &&
        item.minQuantityThreshold != null &&
        item.quantity! <= item.minQuantityThreshold!;

    if (!isOut && !isLow) continue;

    final room = rooms.cast<dynamic>().firstWhere(
          (r) => r.id == item.roomId,
          orElse: () => null,
        );
    final floor = room != null
        ? floors.cast<dynamic>().firstWhere(
              (f) => f.id == room.floorId,
              orElse: () => null,
            )
        : null;

    alerts.add(StockAlert(
      itemId: item.id,
      itemName: item.name,
      roomId: item.roomId,
      roomName: room?.name as String? ?? '',
      floorId: room?.floorId as String? ?? '',
      floorName: floor?.name as String? ?? '',
      currentQuantity: item.quantity!,
      threshold: item.minQuantityThreshold,
      status: isOut ? StockStatus.outOfStock : StockStatus.low,
    ));
  }

  // Out-of-stock first, then low stock; alphabetical within group
  alerts.sort((a, b) {
    final statusDiff = b.status.index.compareTo(a.status.index);
    return statusDiff != 0 ? statusDiff : a.itemName.compareTo(b.itemName);
  });

  return alerts;
});

/// Count helpers for badges
final outOfStockCountProvider = Provider<int>(
  (ref) => ref.watch(stockAlertsProvider).where((a) => a.isOutOfStock).length,
);

final lowStockCountProvider = Provider<int>(
  (ref) => ref.watch(stockAlertsProvider).where((a) => a.isLowStock).length,
);
