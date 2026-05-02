import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:workmanager/workmanager.dart';

import 'background/sync_background_task.dart';
import 'core/constants/app_constants.dart';
import 'services/chore_service.dart';
import 'services/safety_check_scheduler.dart';
import 'services/utility_reminder_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/models/activity_log.dart';
import 'data/models/floor.dart';
import 'data/models/hierarchy_level.dart';
import 'data/models/home_task.dart';
import 'data/models/item.dart';
import 'data/models/lending_entry.dart';
import 'data/models/moving_item.dart';
import 'data/models/moving_session.dart';
import 'data/models/room.dart';
import 'data/models/shopping_list_item.dart';
import 'data/models/user.dart';
import 'data/repositories/sync_repository.dart';
import 'services/lan_sync_discovery_service.dart';
import 'services/lan_sync_server.dart';
import 'services/notification_service.dart';
import 'services/sync_engine.dart';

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

  // Open existing boxes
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

  // ── Daily Routines boxes ──────────────────────────────────
  await Hive.openBox<String>(AppConstants.locationHistoryBox);

  // ── Chore Rotation boxes ──────────────────────────────────
  await Hive.openBox<String>(AppConstants.choreDefinitionsBox);
  await Hive.openBox<String>(AppConstants.choreCompletionsBox);
  await Hive.openBox<String>(AppConstants.choreScoresBox);

  // ── Home Safety box ───────────────────────────────────────
  await Hive.openBox<String>(AppConstants.safetyItemsBox);

  // ── Emergency Info boxes ──────────────────────────────────
  await Hive.openBox<String>(AppConstants.householdEmergencyBox);
  await Hive.openBox<String>(AppConstants.memberProfilesBox);

  // ── Utility Meters boxes ──────────────────────────────────
  await Hive.openBox<String>(AppConstants.utilityMetersBox);
  await Hive.openBox<String>(AppConstants.meterReadingsBox);

  // ── Manuals box ───────────────────────────────────────────
  await Hive.openBox<String>(AppConstants.manualsBox);

  // ── LAN Sync boxes (String JSON) ─────────────────────────
  await Hive.openBox<String>(AppConstants.knownDevicesBox);
  await Hive.openBox<String>(AppConstants.deletedRecordsBox);
  await Hive.openBox<String>(AppConstants.pendingConflictsBox);

  // ── Notification service ──────────────────────────────────
  await NotificationService().init();

  // ── Startup services ──────────────────────────────────────
  await ChoreService.instance.runDailyCheck();
  await SafetyCheckScheduler.instance.run();
  await UtilityReminderService.instance.run();

  // ── Device identity ───────────────────────────────────────
  await _initDeviceIdentity();

  // ── WorkManager (background sync) ────────────────────────
  await Workmanager().initialize(
    syncCallbackDispatcher,
    isInDebugMode: false,
  );
  if (SyncRepository.instance.syncEnabled) {
    await registerBackgroundSync(
        SyncRepository.instance.syncIntervalMinutes);
  }

  // ── Start LAN sync services ───────────────────────────────
  // Start on any network connection (wifi, ethernet, even mobile hotspot).
  // LAN sync only reaches peers on the same subnet regardless of type.
  final connectivity = await Connectivity().checkConnectivity();
  if (_hasNetwork(connectivity)) {
    await LanSyncServer.instance.start();
    await LanSyncDiscoveryService.instance.start();
    SyncEngine.instance.startForegroundSync();
  }

  runApp(const ProviderScope(child: HomeStockApp()));
}

/// Resolves the device name from platform APIs and stores it in settings.
Future<void> _initDeviceIdentity() async {
  final repo = SyncRepository.instance;
  // Ensure a deviceId exists
  final _ = repo.deviceId;

  // Set device name if not already set
  if (repo.deviceName == 'HomeStock Device') {
    try {
      final info = DeviceInfoPlugin();
      String name = 'HomeStock Device';
      if (Platform.isAndroid) {
        final android = await info.androidInfo;
        name = android.model;
      } else if (Platform.isIOS) {
        final ios = await info.iosInfo;
        name = ios.name;
      }
      repo.deviceName = name;
    } catch (_) {
      // Keep default name on error
    }
  }

  // Ensure household token exists
  repo.householdToken;
}

/// True when the device has any usable network connection (wifi, ethernet, vpn).
/// We intentionally include non-WiFi connections because some users run the
/// app over a wired ethernet adapter or a USB tethered hotspot.
bool _hasNetwork(List<ConnectivityResult> results) => results.any((r) =>
    r == ConnectivityResult.wifi ||
    r == ConnectivityResult.ethernet ||
    r == ConnectivityResult.vpn ||
    r == ConnectivityResult.other);

class HomeStockApp extends StatefulWidget {
  const HomeStockApp({super.key});

  @override
  State<HomeStockApp> createState() => _HomeStockAppState();
}

class _HomeStockAppState extends State<HomeStockApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Listen for Wi-Fi changes
    Connectivity().onConnectivityChanged.listen(_onConnectivityChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _onForeground();
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _onBackground();
      default:
        break;
    }
  }

  Future<void> _onForeground() async {
    final connectivity = await Connectivity().checkConnectivity();
    if (_hasNetwork(connectivity)) {
      await LanSyncServer.instance.start();
      await LanSyncDiscoveryService.instance.start();
      if (SyncRepository.instance.syncEnabled) {
        SyncEngine.instance.startForegroundSync();
      }
    }
  }

  Future<void> _onBackground() async {
    SyncEngine.instance.stopForegroundSync();
    await LanSyncDiscoveryService.instance.stop();
    await LanSyncServer.instance.stop();
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) async {
    if (_hasNetwork(results)) {
      await LanSyncServer.instance.start();
      await LanSyncDiscoveryService.instance.start();
      SyncEngine.instance.startForegroundSync();
    } else {
      SyncEngine.instance.stopForegroundSync();
      await LanSyncDiscoveryService.instance.stop();
      await LanSyncServer.instance.stop();
    }
  }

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
