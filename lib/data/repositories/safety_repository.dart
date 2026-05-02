import 'package:hive/hive.dart';
import '../models/safety_item.dart';
import '../../core/constants/app_constants.dart';

class SafetyRepository {
  SafetyRepository._();
  static final SafetyRepository instance = SafetyRepository._();

  Box<String> get _box => Hive.box<String>(AppConstants.safetyItemsBox);

  Future<List<SafetyItem>> getAll() async {
    return _box.values
        .map((s) => SafetyItem.fromJsonString(s))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<SafetyItem?> getById(String id) async {
    final s = _box.get(id);
    if (s == null) return null;
    return SafetyItem.fromJsonString(s);
  }

  Future<void> save(SafetyItem item) async {
    // Auto-compute expired status from expiry date
    if (item.expiryDate != null && item.expiryDate!.isBefore(DateTime.now())) {
      item.status = SafetyStatus.expired;
    }
    await _box.put(item.id, item.toJsonString());
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  Future<void> saveAll(List<SafetyItem> items) async {
    for (final item in items) {
      await save(item);
    }
  }

  Future<List<SafetyItem>> getItemsNeedingAttention() async {
    final all = await getAll();
    return all.where((i) => i.needsAttention).toList();
  }

  Future<List<SafetyItem>> getByType(SafetyItemType type) async {
    final all = await getAll();
    return all.where((i) => i.type == type).toList();
  }

  Future<double> getKitReadinessScore() async {
    final kit = await getByType(SafetyItemType.disasterKit);
    if (kit.isEmpty) return 1.0;
    final ok = kit.where((i) => i.status == SafetyStatus.ok).length;
    return ok / kit.length;
  }
}
