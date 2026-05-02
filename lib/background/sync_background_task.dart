import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:workmanager/workmanager.dart';
import '../core/constants/app_constants.dart';
import '../data/models/activity_log.dart';
import '../data/models/floor.dart';
import '../data/models/hierarchy_level.dart';
import '../data/models/home_task.dart';
import '../data/models/item.dart';
import '../data/models/lending_entry.dart';
import '../data/models/moving_item.dart';
import '../data/models/moving_session.dart';
import '../data/models/room.dart';
import '../data/models/shopping_list_item.dart';
import '../data/models/user.dart';
import '../services/lan_sync_discovery_service.dart';
import '../services/sync_engine.dart';

/// Top-level WorkManager dispatcher.
/// IMPORTANT: Must be annotated with @pragma('vm:entry-point') and defined
/// at the top level (not inside a class) for WorkManager to find it.
@pragma('vm:entry-point')
void syncCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    if (taskName != AppConstants.bgSyncTaskName) return true;

    debugPrint('[BgSync] Background sync task started');
    try {
      // Re-initialise Hive in the background isolate
      await Hive.initFlutter();
      _registerAdapters();
      await _openBoxes();

      // Quick discovery (10 seconds)
      await LanSyncDiscoveryService.instance.start();
      await Future.delayed(const Duration(seconds: 10));

      // Run sync
      await SyncEngine.instance.sync();

      // Stop discovery
      await LanSyncDiscoveryService.instance.stop();

      debugPrint('[BgSync] Background sync completed');
      return true;
    } catch (e) {
      debugPrint('[BgSync] Background sync error: $e');
      return false; // WorkManager will retry
    }
  });
}

void _registerAdapters() {
  // Only register if not already registered
  if (!Hive.isAdapterRegistered(0)) {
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
  }
}

Future<void> _openBoxes() async {
  Future<void> openTyped<T>(String name) async {
    if (!Hive.isBoxOpen(name)) await Hive.openBox<T>(name);
  }
  Future<void> openDynamic(String name) async {
    if (!Hive.isBoxOpen(name)) await Hive.openBox(name);
  }
  Future<void> openStr(String name) async {
    if (!Hive.isBoxOpen(name)) await Hive.openBox<String>(name);
  }

  await openTyped<HierarchyLevel>(AppConstants.hierarchyBox);
  await openTyped<Floor>(AppConstants.floorsBox);
  await openTyped<Room>(AppConstants.roomsBox);
  await openTyped<Item>(AppConstants.itemsBox);
  await openTyped<User>(AppConstants.usersBox);
  await openTyped<ActivityLog>(AppConstants.activityLogBox);
  await openDynamic(AppConstants.settingsBox);
  await openTyped<ShoppingListItem>(AppConstants.shoppingListBox);
  await openTyped<LendingEntry>(AppConstants.lendingBox);
  await openTyped<MovingSession>(AppConstants.movingSessionBox);
  await openTyped<MovingItem>(AppConstants.movingItemBox);
  await openTyped<HomeTask>(AppConstants.homeTaskBox);
  await openStr(AppConstants.knownDevicesBox);
  await openStr(AppConstants.deletedRecordsBox);
  await openStr(AppConstants.pendingConflictsBox);
}

/// Registers the periodic background sync task with WorkManager.
/// Call this from main() after Workmanager().initialize().
Future<void> registerBackgroundSync(int intervalMinutes) async {
  // WorkManager minimum on Android is 15 minutes regardless of what we pass.
  final freq = Duration(
      minutes: intervalMinutes < 15 ? 15 : intervalMinutes);

  await Workmanager().registerPeriodicTask(
    AppConstants.bgSyncTaskName,
    AppConstants.bgSyncTaskName,
    frequency: freq,
    constraints: Constraints(
      networkType: NetworkType.connected,
    ),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
  );
  debugPrint('[BgSync] Registered periodic task every ${freq.inMinutes}m');
}

/// Cancels the background sync task (e.g. when sync is disabled).
Future<void> cancelBackgroundSync() async {
  await Workmanager().cancelByUniqueName(AppConstants.bgSyncTaskName);
}
