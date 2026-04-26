import 'package:hive_flutter/hive_flutter.dart';
import '../../models/user.dart';
import '../user_repository.dart';
import '../../../core/constants/app_constants.dart';

class HiveUserRepository implements UserRepository {
  Box<User> get _box => Hive.box<User>(AppConstants.usersBox);

  @override
  Future<List<User>> getAll() async {
    return _box.values.toList();
  }

  @override
  Future<User?> getById(String id) async {
    return _box.get(id);
  }

  @override
  Future<void> save(User user) async {
    await _box.put(user.id, user);
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }
}
