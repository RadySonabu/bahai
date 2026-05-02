/// Stock status for an individual item.
enum StockStatus { outOfStock, low, healthy }

/// A computed stock alert for one item.
///
/// Built by [stockAlertsProvider] — not persisted, purely derived.
class StockAlert {
  final String itemId;
  final String itemName;
  final String roomId;
  final String roomName;
  final String floorId;
  final String floorName;
  final int currentQuantity;
  final int? threshold;
  final StockStatus status;

  const StockAlert({
    required this.itemId,
    required this.itemName,
    required this.roomId,
    required this.roomName,
    required this.floorId,
    required this.floorName,
    required this.currentQuantity,
    this.threshold,
    required this.status,
  });

  bool get isOutOfStock => status == StockStatus.outOfStock;
  bool get isLowStock => status == StockStatus.low;
}
