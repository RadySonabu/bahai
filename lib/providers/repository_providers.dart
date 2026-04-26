import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/floor_repository.dart';
import '../data/repositories/room_repository.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/user_repository.dart';
import '../data/repositories/activity_log_repository.dart';
import '../data/repositories/shopping_list_repository.dart';
import '../data/repositories/lending_repository.dart';
import '../data/repositories/moving_repository.dart';
import '../data/repositories/hive/hive_floor_repository.dart';
import '../data/repositories/hive/hive_room_repository.dart';
import '../data/repositories/hive/hive_item_repository.dart';
import '../data/repositories/hive/hive_user_repository.dart';
import '../data/repositories/hive/hive_activity_log_repository.dart';
import '../data/repositories/hive/hive_shopping_list_repository.dart';
import '../data/repositories/hive/hive_lending_repository.dart';
import '../data/repositories/hive/hive_moving_repository.dart';

final floorRepositoryProvider = Provider<FloorRepository>(
  (_) => HiveFloorRepository(),
);

final roomRepositoryProvider = Provider<RoomRepository>(
  (_) => HiveRoomRepository(),
);

final itemRepositoryProvider = Provider<ItemRepository>(
  (_) => HiveItemRepository(),
);

final userRepositoryProvider = Provider<UserRepository>(
  (_) => HiveUserRepository(),
);

final activityLogRepositoryProvider = Provider<ActivityLogRepository>(
  (_) => HiveActivityLogRepository(),
);

final shoppingListRepositoryProvider = Provider<ShoppingListRepository>(
  (_) => HiveShoppingListRepository(),
);

final lendingRepositoryProvider = Provider<LendingRepository>(
  (_) => HiveLendingRepository(),
);

final movingRepositoryProvider = Provider<MovingRepository>(
  (_) => HiveMovingRepository(),
);
