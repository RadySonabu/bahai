import 'package:hive_flutter/hive_flutter.dart';
import '../../models/floor.dart';
import '../floor_repository.dart';
import '../../../core/constants/app_constants.dart';

class HiveFloorRepository implements FloorRepository {
  Box<Floor> get _box => Hive.box<Floor>(AppConstants.floorsBox);

  @override
  Future<List<Floor>> getAll() async {
    final list = _box.values.toList();
    list.sort((a, b) => a.order.compareTo(b.order));
    return list;
  }

  @override
  Future<Floor?> getById(String id) async {
    try {
      return _box.values.firstWhere((f) => f.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(Floor floor) async {
    await _box.put(floor.id, floor);
  }

  @override
  Future<void> saveAll(List<Floor> floors) async {
    final map = {for (final f in floors) f.id: f};
    await _box.putAll(map);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }
}
