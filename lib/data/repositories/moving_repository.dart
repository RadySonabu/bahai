import '../models/moving_session.dart';
import '../models/moving_item.dart';

abstract class MovingRepository {
  Future<MovingSession?> getActiveSession();
  Future<List<MovingSession>> getAllSessions();
  Future<void> saveSession(MovingSession session);
  Future<void> deleteSession(String id);

  Future<List<MovingItem>> getItemsBySession(String sessionId);
  Future<void> saveMovingItem(MovingItem item);
  Future<void> deleteMovingItem(String id);
  Future<void> deleteMovingItemsBySession(String sessionId);
}
