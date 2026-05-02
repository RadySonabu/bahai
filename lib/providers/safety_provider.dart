import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/app_constants.dart';
import '../data/models/safety_item.dart';
import '../data/models/activity_log.dart';
import '../data/repositories/safety_repository.dart';
import '../services/activity_log_service.dart';
import '../services/notification_service.dart';

const _uuid = Uuid();
final _safetyRepo = SafetyRepository.instance;

class SafetyNotifier extends AsyncNotifier<List<SafetyItem>> {
  @override
  Future<List<SafetyItem>> build() => _safetyRepo.getAll();

  Future<void> add(SafetyItem item) async {
    await _safetyRepo.save(item);
    _scheduleNotif(item);
    state = AsyncData(await _safetyRepo.getAll());
  }

  Future<void> save(SafetyItem item) async {
    item.updatedAt = DateTime.now();
    await _safetyRepo.save(item);
    _scheduleNotif(item);
    state = AsyncData(await _safetyRepo.getAll());
  }

  Future<void> delete(String id) async {
    await _safetyRepo.delete(id);
    await NotificationService().cancelSafetyCheck(id);
    state = AsyncData(await _safetyRepo.getAll());
  }

  Future<void> importPresets(List<SafetyItem> items) async {
    await _safetyRepo.saveAll(items);
    // Mark presets as loaded
    await Hive.box(AppConstants.settingsBox)
        .put(AppConstants.safetyPresetsLoadedKey, true);
    for (final item in items) {
      _scheduleNotif(item);
    }
    state = AsyncData(await _safetyRepo.getAll());
  }

  /// Quick-check: sets status = ok, updates timestamps, schedules next check.
  Future<void> checkItem(String id) async {
    final item = await _safetyRepo.getById(id);
    if (item == null) return;

    final now = DateTime.now();
    item.status = SafetyStatus.ok;
    item.lastCheckedAt = now;
    item.checkedByUserId = _currentUserId();
    if (item.checkIntervalDays != null) {
      item.nextCheckDueAt =
          now.add(Duration(days: item.checkIntervalDays!));
    }
    item.updatedAt = now;
    await _safetyRepo.save(item);

    await ActivityLogService().log(
      action: ActivityAction.safetyItemChecked,
      entityType: EntityType.safetyItem,
      entityId: item.id,
      entityName: item.name,
      metadata: {},
    );

    _scheduleNotif(item);
    state = AsyncData(await _safetyRepo.getAll());
  }

  /// Update status (needs attention / missing / expired / ok).
  Future<void> updateStatus(String id, SafetyStatus status,
      {String? note}) async {
    final item = await _safetyRepo.getById(id);
    if (item == null) return;

    final oldStatus = item.status;
    item.status = status;
    if (note != null) item.note = note;
    item.updatedAt = DateTime.now();
    await _safetyRepo.save(item);

    await ActivityLogService().log(
      action: ActivityAction.safetyItemStatusChanged,
      entityType: EntityType.safetyItem,
      entityId: item.id,
      entityName: item.name,
      metadata: {
        'oldStatus': oldStatus.name,
        'newStatus': status.name,
      },
    );

    state = AsyncData(await _safetyRepo.getAll());
  }

  void _scheduleNotif(SafetyItem item) {
    if (item.nextCheckDueAt != null) {
      NotificationService().scheduleSafetyCheck(
        itemId: item.id,
        itemName: item.name,
        dueAt: item.nextCheckDueAt!,
      );
    }
  }

  String? _currentUserId() {
    try {
      return Hive.box(AppConstants.settingsBox)
          .get(AppConstants.currentUserIdKey) as String?;
    } catch (_) {
      return null;
    }
  }
}

final safetyProvider =
    AsyncNotifierProvider<SafetyNotifier, List<SafetyItem>>(SafetyNotifier.new);

// ── Derived providers ──────────────────────────────────────────────────────

final safetyChecklistProvider =
    Provider<AsyncValue<List<SafetyItem>>>((ref) {
  return ref.watch(safetyProvider).whenData(
        (items) => items
            .where((i) => i.type == SafetyItemType.safetyChecklist)
            .toList(),
      );
});

final disasterKitProvider =
    Provider<AsyncValue<List<SafetyItem>>>((ref) {
  return ref.watch(safetyProvider).whenData(
        (items) =>
            items.where((i) => i.type == SafetyItemType.disasterKit).toList(),
      );
});

/// Count of safety items needing attention (overdue, expired, missing, etc.)
final safetyAttentionCountProvider = Provider<int>((ref) {
  final items = ref.watch(safetyProvider).valueOrNull ?? [];
  return items.where((i) => i.needsAttention).length;
});

/// Kit readiness score (0.0–1.0)
final kitReadinessProvider = Provider<double>((ref) {
  final items = ref.watch(safetyProvider).valueOrNull ?? [];
  final kit = items.where((i) => i.type == SafetyItemType.disasterKit).toList();
  if (kit.isEmpty) return 1.0;
  final ok = kit.where((i) => i.status == SafetyStatus.ok).length;
  return ok / kit.length;
});

/// Whether safety presets have already been loaded.
final safetyPresetsLoadedProvider = Provider<bool>((ref) {
  try {
    return Hive.box(AppConstants.settingsBox)
        .get(AppConstants.safetyPresetsLoadedKey, defaultValue: false) as bool;
  } catch (_) {
    return false;
  }
});

/// Helper to build a SafetyItem from a preset template.
SafetyItem buildPresetItem({
  required String name,
  required SafetyCategory category,
  required SafetyItemType type,
  int? checkIntervalDays,
  bool hasExpiry = false,
}) {
  final now = DateTime.now();
  return SafetyItem(
    id: _uuid.v4(),
    name: name,
    category: category,
    type: type,
    status: SafetyStatus.notChecked,
    checkIntervalDays: checkIntervalDays,
    createdAt: now,
    updatedAt: now,
  );
}
