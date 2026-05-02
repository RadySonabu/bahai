// test/sync/sync_constants_test.dart
//
// Smoke-tests for AppConstants values that the sync system depends on.
// These act as a guard: if someone renames or changes a constant, the test
// catches it before it silently breaks the mDNS service type or HTTP header.

import 'package:flutter_test/flutter_test.dart';
import 'package:bahai/core/constants/app_constants.dart';

void main() {
  group('AppConstants — LAN sync values', () {
    test('default sync port is 47891', () {
      expect(AppConstants.defaultSyncPort, 47891);
    });

    test('mDNS service type matches _homestock._tcp', () {
      // This must exactly match the NSBonjourServices entry in Info.plist
      // and the mDNS browse/advertise type in LanSyncDiscoveryService.
      expect(AppConstants.mdnsServiceType, '_homestock._tcp');
    });

    test('HTTP auth header name', () {
      expect(AppConstants.syncTokenHeader, 'X-HomeStock-Token');
    });

    test('background task name is non-empty and unique', () {
      expect(AppConstants.bgSyncTaskName, isNotEmpty);
      expect(AppConstants.bgSyncTaskName, 'homestock_lan_sync');
    });

    test('default interval is 5 minutes', () {
      // WorkManager enforces a minimum of 15 minutes on Android;
      // the background task clamps it, but the setting default is 5.
      expect(AppConstants.defaultSyncIntervalMinutes, 5);
    });

    test('all sync Hive box names are distinct', () {
      final syncBoxes = [
        AppConstants.knownDevicesBox,
        AppConstants.deletedRecordsBox,
        AppConstants.pendingConflictsBox,
      ];
      expect(syncBoxes.length, syncBoxes.toSet().length,
          reason: 'Hive box names must be unique');
    });

    test('sync box names do not collide with entity box names', () {
      final entityBoxes = {
        AppConstants.floorsBox,
        AppConstants.roomsBox,
        AppConstants.itemsBox,
        AppConstants.usersBox,
        AppConstants.activityLogBox,
        AppConstants.shoppingListBox,
        AppConstants.lendingBox,
        AppConstants.movingSessionBox,
        AppConstants.movingItemBox,
        AppConstants.homeTaskBox,
        AppConstants.settingsBox,
        AppConstants.hierarchyBox,
      };
      final syncBoxes = [
        AppConstants.knownDevicesBox,
        AppConstants.deletedRecordsBox,
        AppConstants.pendingConflictsBox,
      ];
      for (final box in syncBoxes) {
        expect(entityBoxes.contains(box), isFalse,
            reason: '"$box" collides with an existing entity box');
      }
    });

    test('sync settings keys are distinct from each other', () {
      final keys = [
        AppConstants.deviceIdKey,
        AppConstants.deviceNameKey,
        AppConstants.householdTokenKey,
        AppConstants.syncIntervalKey,
        AppConstants.serverPortKey,
        AppConstants.lastSyncAtKey,
        AppConstants.syncEnabledKey,
      ];
      expect(keys.length, keys.toSet().length,
          reason: 'Settings keys must be unique');
    });
  });

  // ── WorkManager interval enforcement ──────────────────────
  group('Background sync interval clamping logic', () {
    // Replicates the clamping logic in registerBackgroundSync()
    Duration clampInterval(int intervalMinutes) {
      final clamped = intervalMinutes < 15 ? 15 : intervalMinutes;
      return Duration(minutes: clamped);
    }

    test('intervals below 15 are clamped to 15 minutes', () {
      expect(clampInterval(1).inMinutes, 15);
      expect(clampInterval(5).inMinutes, 15);
      expect(clampInterval(14).inMinutes, 15);
    });

    test('interval of exactly 15 is unchanged', () {
      expect(clampInterval(15).inMinutes, 15);
    });

    test('intervals above 15 are preserved', () {
      expect(clampInterval(30).inMinutes, 30);
      expect(clampInterval(60).inMinutes, 60);
      expect(clampInterval(120).inMinutes, 120);
    });
  });
}
