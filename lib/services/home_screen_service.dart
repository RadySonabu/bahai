import 'dart:io';
import 'package:flutter/material.dart';
import '../data/models/item.dart';
import '../data/models/room.dart';
import '../data/models/floor.dart';
import '../data/models/lending_entry.dart';
import '../data/models/moving_session.dart';
import '../data/models/moving_item.dart';
import '../providers/item_fields_provider.dart';

// ── Quick Action Model ─────────────────────────────────────────────────────

enum QuickActionType { addItem, shoppingList, lendItem, startPacking, useItem }

class QuickActionItem {
  final QuickActionType type;
  final bool enabled;
  QuickActionItem({required this.type, required this.enabled});

  QuickActionItem copyWith({bool? enabled}) =>
      QuickActionItem(type: type, enabled: enabled ?? this.enabled);

  Map<String, dynamic> toJson() => {'type': type.name, 'enabled': enabled};
  static QuickActionItem fromJson(Map<String, dynamic> j) => QuickActionItem(
        type: QuickActionType.values.firstWhere((e) => e.name == j['type']),
        enabled: j['enabled'] as bool,
      );
}

// ── Card Visibility ────────────────────────────────────────────────────────

class CardVisibilityConfig {
  final bool showExpiry;
  final bool showWarranty;
  final bool showLending;
  final bool showStock;
  final bool showInsights;
  final bool showHealth;
  final bool showRecent;

  const CardVisibilityConfig({
    this.showExpiry = true,
    this.showWarranty = true,
    this.showLending = true,
    this.showStock = true,
    this.showInsights = true,
    this.showHealth = true,
    this.showRecent = true,
  });
}

// ── Insights ───────────────────────────────────────────────────────────────

class InsightsData {
  final double? totalValue;
  final Room? mostStockedRoom;
  final int mostStockedRoomCount;
  final Item? lastModifiedItem;
  final List<FloorItemCount> itemsPerFloor;

  const InsightsData({
    this.totalValue,
    this.mostStockedRoom,
    this.mostStockedRoomCount = 0,
    this.lastModifiedItem,
    this.itemsPerFloor = const [],
  });
}

class FloorItemCount {
  final Floor floor;
  final int count;
  FloorItemCount(this.floor, this.count);
}

// ── Health Score ───────────────────────────────────────────────────────────

class HealthTip {
  final String message;
  HealthTip(this.message);
}

class HealthScoreResult {
  final int score;
  final String label;
  final Color color;
  final List<HealthTip> tips;

  const HealthScoreResult({
    required this.score,
    required this.label,
    required this.color,
    required this.tips,
  });
}

// ── HomeScreenData ─────────────────────────────────────────────────────────

class HomeScreenData {
  final List<Item> allItems;
  final List<Item> expiringItems;
  final List<Item> warrantyItems;
  final List<LendingEntry> overdueLeadings;
  final List<Item> lowStockItems;
  final List<Item> outOfStockItems;
  final InsightsData insights;
  final HealthScoreResult healthScore;
  final List<Item> recentItems;
  final MovingSession? activeMovingSession;
  final List<MovingItem> movingItems;
  final List<Room> rooms;
  final List<Floor> floors;
  final List<QuickActionItem> quickActions;
  final CardVisibilityConfig cardVisibility;
  final int totalItems;
  final int totalRooms;
  final int totalFloors;
  final int totalUsers;

  const HomeScreenData({
    required this.allItems,
    required this.expiringItems,
    required this.warrantyItems,
    required this.overdueLeadings,
    required this.lowStockItems,
    required this.outOfStockItems,
    required this.insights,
    required this.healthScore,
    required this.recentItems,
    required this.activeMovingSession,
    required this.movingItems,
    required this.rooms,
    required this.floors,
    required this.quickActions,
    required this.cardVisibility,
    required this.totalItems,
    required this.totalRooms,
    required this.totalFloors,
    required this.totalUsers,
  });
}

// ── HomeCard ───────────────────────────────────────────────────────────────

enum HomeCardType {
  quickActions,
  expiryAlerts,
  warrantyAlerts,
  overdueLeadings,
  stockAlerts,
  insights,
  healthScore,
  movingProgress,
  recentlyAdded,
  tasks,
  homeSafety,
  choreLeaderboard,
  emergencyInfoSetup,
}

class HomeCard {
  final HomeCardType type;
  final int urgencyScore;
  HomeCard({required this.type, required this.urgencyScore});
}

// ── Health Score Calculator ────────────────────────────────────────────────

HealthScoreResult calculateHealthScore({
  required List<Item> items,
  required List<LendingEntry> lendings,
  required Set<ItemField> enabledFields,
}) {
  if (items.isEmpty) {
    return HealthScoreResult(
      score: 0,
      label: "Let's Get Started 🚀",
      color: Colors.red,
      tips: [HealthTip('Add your first item to HomeStock')],
    );
  }

  final n = items.length;

  // Criteria: id, weight, rawScore (0.0–1.0), isActive, tipText
  final criteria = <_Criterion>[
    _Criterion(
      id: 'photo',
      weight: 25,
      rawScore: items.where((i) => i.photoPath != null && File(i.photoPath!).existsSync()).length / n,
      tipText: 'Add photos to ${n - items.where((i) => i.photoPath != null).length} more items',
      isActive: true,
    ),
    _Criterion(
      id: 'tags',
      weight: 20,
      rawScore: items.where((i) => i.tags.isNotEmpty).length / n,
      tipText: 'Add tags to ${n - items.where((i) => i.tags.isNotEmpty).length} more items to improve findability',
      isActive: true,
    ),
    _Criterion(
      id: 'quantity',
      weight: 15,
      rawScore: enabledFields.contains(ItemField.quantity)
          ? items.where((i) => i.quantity != null).length / n
          : 1.0,
      tipText: 'Set quantity for more items to track stock levels',
      isActive: enabledFields.contains(ItemField.quantity),
    ),
    _Criterion(
      id: 'purchaseDate',
      weight: 15,
      rawScore: enabledFields.contains(ItemField.purchaseDate)
          ? items.where((i) => i.purchaseDate != null).length / n
          : 1.0,
      tipText: 'Record purchase dates for your items',
      isActive: enabledFields.contains(ItemField.purchaseDate),
    ),
    _Criterion(
      id: 'expiryDate',
      weight: 15,
      rawScore: enabledFields.contains(ItemField.expiryDate)
          ? (items.isEmpty ? 1.0 : items.where((i) => i.expiryDate != null).length / n)
          : 1.0,
      tipText: 'Set expiry dates for perishable items',
      isActive: enabledFields.contains(ItemField.expiryDate),
    ),
    _Criterion(
      id: 'noOverdueLendings',
      weight: 5,
      rawScore: lendings.any((l) =>
              !l.isReturned &&
              l.dueDate != null &&
              l.dueDate!.isBefore(DateTime.now()))
          ? 0.0
          : 1.0,
      tipText: 'Follow up on overdue lending items',
      isActive: true,
    ),
    _Criterion(
      id: 'noOutOfStock',
      weight: 5,
      rawScore: enabledFields.contains(ItemField.quantity) &&
              items.any((i) => i.quantity != null && i.quantity == 0)
          ? 0.0
          : 1.0,
      tipText: 'Restock out-of-stock items',
      isActive: enabledFields.contains(ItemField.quantity),
    ),
  ];

  final active = criteria.where((c) => c.isActive).toList();
  final totalWeight = active.fold<int>(0, (s, c) => s + c.weight);

  double rawScore = 0;
  for (final c in active) {
    rawScore += c.rawScore * c.weight;
  }
  final score = totalWeight == 0
      ? 0
      : (rawScore / totalWeight * 100).round().clamp(0, 100);

  // Tips: lowest scoring active criteria, skip perfect ones
  final tipsSource = active
      .where((c) => c.rawScore < 0.99)
      .toList()
    ..sort((a, b) => a.rawScore.compareTo(b.rawScore));
  final tips = tipsSource.take(3).map((c) => HealthTip(c.tipText)).toList();

  String label;
  Color color;
  if (score >= 90) {
    label = 'Spotless! 🏆';
    color = Colors.green;
  } else if (score >= 75) {
    label = 'Well Organized! ✨';
    color = Colors.green;
  } else if (score >= 60) {
    label = 'Looking Good 👍';
    color = Colors.amber;
  } else if (score >= 45) {
    label = 'Needs Some Love 🛠️';
    color = Colors.amber;
  } else if (score >= 30) {
    label = 'Needs Attention ⚠️';
    color = Colors.orange;
  } else {
    label = "Let's Get Started 🚀";
    color = Colors.red;
  }

  return HealthScoreResult(score: score, label: label, color: color, tips: tips);
}

class _Criterion {
  final String id;
  final int weight;
  final double rawScore;
  final String tipText;
  final bool isActive;
  const _Criterion({
    required this.id,
    required this.weight,
    required this.rawScore,
    required this.tipText,
    required this.isActive,
  });
}

// ── Insights Calculator ────────────────────────────────────────────────────

InsightsData calculateInsights({
  required List<Item> items,
  required List<Room> rooms,
  required List<Floor> floors,
}) {
  if (items.isEmpty) return const InsightsData();

  // Total value
  final priceItems = items.where((i) => i.purchasePrice != null);
  final totalValue = priceItems.isEmpty
      ? null
      : priceItems.fold<double>(0, (s, i) => s + i.purchasePrice!);

  // Most stocked room
  Room? mostStockedRoom;
  int mostStockedCount = 0;
  for (final room in rooms) {
    final count = items.where((i) => i.roomId == room.id).length;
    if (count > mostStockedCount) {
      mostStockedCount = count;
      mostStockedRoom = room;
    }
  }

  // Last modified item
  Item? lastModified;
  for (final item in items) {
    if (lastModified == null || item.updatedAt.isAfter(lastModified.updatedAt)) {
      lastModified = item;
    }
  }

  // Items per floor
  final perFloor = <FloorItemCount>[];
  for (final floor in floors) {
    final floorRooms = rooms.where((r) => r.floorId == floor.id).map((r) => r.id).toSet();
    final count = items.where((i) => floorRooms.contains(i.roomId)).length;
    perFloor.add(FloorItemCount(floor, count));
  }
  perFloor.sort((a, b) => b.count.compareTo(a.count));

  return InsightsData(
    totalValue: totalValue,
    mostStockedRoom: mostStockedRoom,
    mostStockedRoomCount: mostStockedCount,
    lastModifiedItem: lastModified,
    itemsPerFloor: perFloor,
  );
}
