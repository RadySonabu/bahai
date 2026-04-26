import 'package:hive_flutter/hive_flutter.dart';
import '../../models/moving_session.dart';
import '../../models/moving_item.dart';
import '../moving_repository.dart';
import '../../../core/constants/app_constants.dart';

class HiveMovingRepository implements MovingRepository {
  Box<MovingSession> get _sessions =>
      Hive.box<MovingSession>(AppConstants.movingSessionBox);
  Box<MovingItem> get _items =>
      Hive.box<MovingItem>(AppConstants.movingItemBox);

  @override
  Future<MovingSession?> getActiveSession() async {
    try {
      return _sessions.values.firstWhere((s) => s.isActive);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<MovingSession>> getAllSessions() async =>
      _sessions.values.toList();

  @override
  Future<void> saveSession(MovingSession session) async {
    await _sessions.put(session.id, session);
  }

  @override
  Future<void> deleteSession(String id) async {
    await _sessions.delete(id);
  }

  @override
  Future<List<MovingItem>> getItemsBySession(String sessionId) async =>
      _items.values.where((i) => i.sessionId == sessionId).toList();

  @override
  Future<void> saveMovingItem(MovingItem item) async {
    await _items.put(item.id, item);
  }

  @override
  Future<void> deleteMovingItem(String id) async {
    await _items.delete(id);
  }

  @override
  Future<void> deleteMovingItemsBySession(String sessionId) async {
    final keys = _items.values
        .where((i) => i.sessionId == sessionId)
        .map((i) => i.id)
        .toList();
    await _items.deleteAll(keys);
  }
}
