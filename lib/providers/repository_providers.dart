import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/floor_repository.dart';
import '../data/repositories/room_repository.dart';
import '../data/repositories/item_repository.dart';
import '../data/repositories/hive/hive_floor_repository.dart';
import '../data/repositories/hive/hive_room_repository.dart';
import '../data/repositories/hive/hive_item_repository.dart';

final floorRepositoryProvider = Provider<FloorRepository>(
  (_) => HiveFloorRepository(),
);

final roomRepositoryProvider = Provider<RoomRepository>(
  (_) => HiveRoomRepository(),
);

final itemRepositoryProvider = Provider<ItemRepository>(
  (_) => HiveItemRepository(),
);
