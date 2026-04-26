import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'core/constants/app_constants.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/models/activity_log.dart';
import 'data/models/floor.dart';
import 'data/models/hierarchy_level.dart';
import 'data/models/item.dart';
import 'data/models/room.dart';
import 'data/models/user.dart';
import 'data/models/shopping_list_item.dart';
import 'data/models/lending_entry.dart';
import 'data/models/moving_session.dart';
import 'data/models/moving_item.dart';
import 'data/models/home_task.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Timezone init ─────────────────────────────────────────
  tz.initializeTimeZones();

  // ── Hive init ────────────────────────────────────────────
  await Hive.initFlutter();

  // Register adapters
  Hive.registerAdapter(HierarchyLevelAdapter());
  Hive.registerAdapter(FloorAdapter());
  Hive.registerAdapter(RoomAdapter());
  Hive.registerAdapter(ItemAdapter());
  Hive.registerAdapter(UserAdapter());
  Hive.registerAdapter(ActivityLogAdapter());
  Hive.registerAdapter(ShoppingListItemAdapter());
  Hive.registerAdapter(LendingEntryAdapter());
  Hive.registerAdapter(MovingSessionAdapter());
  Hive.registerAdapter(MovingItemAdapter());
  Hive.registerAdapter(HomeTaskAdapter());

  // Open boxes
  await Hive.openBox<HierarchyLevel>(AppConstants.hierarchyBox);
  await Hive.openBox<Floor>(AppConstants.floorsBox);
  await Hive.openBox<Room>(AppConstants.roomsBox);
  await Hive.openBox<Item>(AppConstants.itemsBox);
  await Hive.openBox<User>(AppConstants.usersBox);
  await Hive.openBox<ActivityLog>(AppConstants.activityLogBox);
  await Hive.openBox(AppConstants.settingsBox);
  await Hive.openBox<ShoppingListItem>(AppConstants.shoppingListBox);
  await Hive.openBox<LendingEntry>(AppConstants.lendingBox);
  await Hive.openBox<MovingSession>(AppConstants.movingSessionBox);
  await Hive.openBox<MovingItem>(AppConstants.movingItemBox);
  await Hive.openBox<HomeTask>(AppConstants.homeTaskBox);

  // ── Notification service init ────────────────────────────
  await NotificationService().init();

  // Note: SeedData.initIfNeeded() is now called from onboarding completion,
  // not auto-run here. The router handles redirect to /onboarding if needed.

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
