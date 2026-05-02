import 'dart:io';
import 'package:hive/hive.dart';
import '../models/manual.dart';
import '../../core/constants/app_constants.dart';

class ManualRepository {
  ManualRepository._();
  static final ManualRepository instance = ManualRepository._();

  Box<String> get _box => Hive.box<String>(AppConstants.manualsBox);

  List<Manual> getAll() => _box.values
      .map((s) => Manual.fromJsonString(s))
      .toList()
    ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  Manual? getById(String id) {
    final s = _box.get(id);
    if (s == null) return null;
    return Manual.fromJsonString(s);
  }

  List<Manual> getForItem(String itemId) =>
      getAll().where((m) => m.linkedItemId == itemId).toList();

  List<Manual> searchManuals(String query) {
    if (query.trim().isEmpty) return getAll();
    final q = query.trim().toLowerCase();
    return getAll().where((m) {
      return m.title.toLowerCase().contains(q) ||
          (m.brand?.toLowerCase().contains(q) ?? false) ||
          (m.modelNumber?.toLowerCase().contains(q) ?? false) ||
          m.tags.any((t) => t.toLowerCase().contains(q)) ||
          (m.notes?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<void> save(Manual manual) async {
    await _box.put(manual.id, manual.toJsonString());
  }

  /// Deletes manual and all associated local files.
  Future<void> deleteManual(String id) async {
    final s = _box.get(id);
    if (s == null) return;
    final manual = Manual.fromJsonString(s);
    // Delete local files
    for (final file in manual.files) {
      try {
        final f = File(file.filePath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    await _box.delete(id);
  }

  /// Returns all unique brands across all manuals.
  List<String> getAllBrands() {
    final brands = getAll()
        .where((m) => m.brand != null && m.brand!.isNotEmpty)
        .map((m) => m.brand!)
        .toSet()
        .toList()
      ..sort();
    return brands;
  }
}
