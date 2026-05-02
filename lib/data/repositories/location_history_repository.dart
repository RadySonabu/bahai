import 'dart:convert';
import 'package:hive/hive.dart';
import '../models/location_history_entry.dart';
import '../../core/constants/app_constants.dart';

/// Persists [LocationHistoryEntry] records in a [Box<String>] (JSON-encoded).
///
/// Key = entry.id so each entry has its own slot.
/// Querying by itemId requires a linear scan; since total entries are small
/// (typically <200 entries for a home) this is acceptable.
class LocationHistoryRepository {
  Box<String> get _box =>
      Hive.box<String>(AppConstants.locationHistoryBox);

  Future<List<LocationHistoryEntry>> getByItemId(String itemId) async {
    final entries = _box.values
        .map(_parse)
        .whereType<LocationHistoryEntry>()
        .where((e) => e.itemId == itemId)
        .toList();
    entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return entries;
  }

  Future<void> save(LocationHistoryEntry entry) async {
    await _box.put(entry.id, jsonEncode(entry.toJson()));
  }

  Future<void> deleteByItemId(String itemId) async {
    final toDelete = _box.keys
        .where((k) {
          final e = _parse(_box.get(k.toString()) ?? '');
          return e?.itemId == itemId;
        })
        .toList();
    await _box.deleteAll(toDelete);
  }

  LocationHistoryEntry? _parse(String raw) {
    if (raw.isEmpty) return null;
    try {
      return LocationHistoryEntry.fromJson(
          jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
