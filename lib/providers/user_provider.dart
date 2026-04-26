import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/app_constants.dart';
import '../data/models/user.dart';
import 'repository_providers.dart';

const _uuid = Uuid();

// ── Active User ID ─────────────────────────────────────────────────────────

final activeUserIdProvider = StateProvider<String?>((ref) {
  final box = Hive.box(AppConstants.settingsBox);
  return box.get(AppConstants.currentUserIdKey) as String?;
});

// ── Active User ────────────────────────────────────────────────────────────

final activeUserProvider = Provider<User?>((ref) {
  final userId = ref.watch(activeUserIdProvider);
  if (userId == null) return null;
  final usersAsync = ref.watch(usersProvider);
  return usersAsync.valueOrNull?.cast<User?>().firstWhere(
        (u) => u?.id == userId,
        orElse: () => null,
      );
});

// ── Users Notifier ─────────────────────────────────────────────────────────

class UsersNotifier extends AsyncNotifier<List<User>> {
  @override
  Future<List<User>> build() => _fetch();

  Future<List<User>> _fetch() =>
      ref.read(userRepositoryProvider).getAll();

  Future<void> add({
    required String name,
    required String avatarColor,
    required UserRole role,
  }) async {
    final user = User(
      id: _uuid.v4(),
      name: name,
      createdAt: DateTime.now(),
      avatarColor: avatarColor,
      roleIndex: role.index,
    );
    await ref.read(userRepositoryProvider).save(user);
    state = AsyncData(await _fetch());
  }

  Future<void> save(User user) async {
    await ref.read(userRepositoryProvider).save(user);
    state = AsyncData(await _fetch());
  }

  Future<void> updateRole(String id, UserRole role) async {
    final repo = ref.read(userRepositoryProvider);
    final user = await repo.getById(id);
    if (user == null) return;
    user.role = role;
    await repo.save(user);
    state = AsyncData(await _fetch());
  }

  Future<void> delete(String id) async {
    await ref.read(userRepositoryProvider).delete(id);
    state = AsyncData(await _fetch());
  }

  Future<void> setActiveUser(String id) async {
    final box = Hive.box(AppConstants.settingsBox);
    await box.put(AppConstants.currentUserIdKey, id);
    ref.read(activeUserIdProvider.notifier).state = id;
  }
}

final usersProvider =
    AsyncNotifierProvider<UsersNotifier, List<User>>(UsersNotifier.new);
