import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../core/constants/app_constants.dart';
import '../services/home_screen_service.dart';

// ── Quick Actions ──────────────────────────────────────────────────────────

const _defaultActions = [
  QuickActionType.addItem,
  QuickActionType.shoppingList,
  QuickActionType.lendItem,
  QuickActionType.startPacking,
];

const _qaKey = 'home_quick_actions_config';

List<QuickActionItem> _loadActions(Box box) {
  final raw = box.get(_qaKey) as String?;
  if (raw == null) {
    return _defaultActions
        .map((t) => QuickActionItem(type: t, enabled: true))
        .toList();
  }
  try {
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    return list.map(QuickActionItem.fromJson).toList();
  } catch (_) {
    return _defaultActions
        .map((t) => QuickActionItem(type: t, enabled: true))
        .toList();
  }
}

class QuickActionsNotifier extends Notifier<List<QuickActionItem>> {
  Box get _box => Hive.box(AppConstants.settingsBox);

  @override
  List<QuickActionItem> build() => _loadActions(_box);

  Future<void> toggle(QuickActionType type) async {
    final current = state.firstWhere((a) => a.type == type);
    // Enforce at least 1 enabled
    final enabledCount = state.where((a) => a.enabled).length;
    if (current.enabled && enabledCount <= 1) return;
    state = state
        .map((a) => a.type == type ? a.copyWith(enabled: !a.enabled) : a)
        .toList();
    await _save();
  }

  Future<void> reorder(int oldIndex, int newIndex) async {
    final list = [...state];
    final item = list.removeAt(oldIndex);
    list.insert(newIndex > oldIndex ? newIndex - 1 : newIndex, item);
    state = list;
    await _save();
  }

  Future<void> _save() async {
    await _box.put(_qaKey, jsonEncode(state.map((a) => a.toJson()).toList()));
  }
}

final quickActionsProvider =
    NotifierProvider<QuickActionsNotifier, List<QuickActionItem>>(
        QuickActionsNotifier.new);

// ── Card Visibility ────────────────────────────────────────────────────────

const _cvKeys = {
  'expiry': 'home_card_expiry',
  'warranty': 'home_card_warranty',
  'lending': 'home_card_lending',
  'stock': 'home_card_stock',
  'insights': 'home_card_insights',
  'health': 'home_card_health',
  'recent': 'home_card_recent',
};

class CardVisibilityNotifier extends Notifier<CardVisibilityConfig> {
  Box get _box => Hive.box(AppConstants.settingsBox);

  bool _get(String key) =>
      _box.get(_cvKeys[key]!, defaultValue: true) as bool;

  @override
  CardVisibilityConfig build() => CardVisibilityConfig(
        showExpiry: _get('expiry'),
        showWarranty: _get('warranty'),
        showLending: _get('lending'),
        showStock: _get('stock'),
        showInsights: _get('insights'),
        showHealth: _get('health'),
        showRecent: _get('recent'),
      );

  Future<void> toggle(String key) async {
    final current = _get(key);
    await _box.put(_cvKeys[key]!, !current);
    state = build();
  }
}

final cardVisibilityProvider =
    NotifierProvider<CardVisibilityNotifier, CardVisibilityConfig>(
        CardVisibilityNotifier.new);
