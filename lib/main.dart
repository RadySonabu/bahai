import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/constants/app_constants.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/models/floor.dart';
import 'data/models/hierarchy_level.dart';
import 'data/models/item.dart';
import 'data/models/room.dart';
import 'data/models/user.dart';
import 'data/seed_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Hive init ────────────────────────────────────────────
  await Hive.initFlutter();

  // Register adapters
  Hive.registerAdapter(HierarchyLevelAdapter());
  Hive.registerAdapter(FloorAdapter());
  Hive.registerAdapter(RoomAdapter());
  Hive.registerAdapter(ItemAdapter());
  Hive.registerAdapter(UserAdapter());

  // Open boxes
  await Hive.openBox<HierarchyLevel>(AppConstants.hierarchyBox);
  await Hive.openBox<Floor>(AppConstants.floorsBox);
  await Hive.openBox<Room>(AppConstants.roomsBox);
  await Hive.openBox<Item>(AppConstants.itemsBox);
  await Hive.openBox<User>(AppConstants.usersBox);
  await Hive.openBox(AppConstants.settingsBox);

  // Seed first-launch data
  await SeedData.initIfNeeded();

  runApp(const ProviderScope(child: HomeStockApp()));
}

class HomeStockApp extends StatelessWidget {
  const HomeStockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      routerConfig: appRouter,
    );
  }
}
