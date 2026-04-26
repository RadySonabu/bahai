import 'package:hive_flutter/hive_flutter.dart';
import '../../models/lending_entry.dart';
import '../lending_repository.dart';
import '../../../core/constants/app_constants.dart';

class HiveLendingRepository implements LendingRepository {
  Box<LendingEntry> get _box =>
      Hive.box<LendingEntry>(AppConstants.lendingBox);

  @override
  Future<List<LendingEntry>> getAll() async {
    final list = _box.values.toList();
    list.sort((a, b) => b.lentDate.compareTo(a.lentDate));
    return list;
  }

  @override
  Future<void> save(LendingEntry entry) async {
    await _box.put(entry.id, entry);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }
}
