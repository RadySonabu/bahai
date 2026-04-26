import '../models/user.dart';

abstract class UserRepository {
  Future<List<User>> getAll();
  Future<User?> getById(String id);
  Future<void> save(User user);
  Future<void> delete(String id);
}
