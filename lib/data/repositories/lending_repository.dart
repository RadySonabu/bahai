import '../models/lending_entry.dart';

abstract class LendingRepository {
  Future<List<LendingEntry>> getAll();
  Future<void> save(LendingEntry entry);
  Future<void> delete(String id);
}
