// test/sync/sync_models_test.dart
//
// Unit tests for all LAN-sync plain-Dart models:
//   • DeviceInfo   – JSON round-trip, isOnline, isRecent
//   • DeletedRecord – JSON round-trip
//   • SyncConflict  – JSON round-trip, diffedFields
//   • ManifestEntry – JSON round-trip
//   • SyncManifest  – JSON round-trip (full + string helpers)

import 'package:flutter_test/flutter_test.dart';
import 'package:bahai/data/models/sync/device_info.dart';
import 'package:bahai/data/models/sync/deleted_record.dart';
import 'package:bahai/data/models/sync/sync_conflict.dart';
import 'package:bahai/data/models/sync/sync_manifest.dart';

void main() {
  // ────────────────────────────────────────────────────────────
  // DeviceInfo
  // ────────────────────────────────────────────────────────────
  group('DeviceInfo', () {
    final now = DateTime.now();
    final device = DeviceInfo(
      deviceId: 'dev-001',
      deviceName: 'Kitchen Phone',
      platform: 'android',
      lastSeen: now,
      ipAddress: '192.168.1.42',
      port: 47891,
      appVersion: '1.2.3',
    );

    test('toJson / fromJson round-trip preserves all fields', () {
      final json = device.toJson();
      final restored = DeviceInfo.fromJson(json);

      expect(restored.deviceId, 'dev-001');
      expect(restored.deviceName, 'Kitchen Phone');
      expect(restored.platform, 'android');
      expect(restored.ipAddress, '192.168.1.42');
      expect(restored.port, 47891);
      expect(restored.appVersion, '1.2.3');
      expect(restored.lastSeen.toIso8601String(),
          now.toIso8601String());
    });

    test('toJsonString / fromJsonString round-trip', () {
      final s = device.toJsonString();
      final restored = DeviceInfo.fromJsonString(s);
      expect(restored.deviceId, device.deviceId);
      expect(restored.port, device.port);
    });

    test('appVersion may be null', () {
      final noVersion = DeviceInfo(
        deviceId: 'x',
        deviceName: 'Old Device',
        platform: 'ios',
        lastSeen: now,
        ipAddress: '10.0.0.1',
        port: 47891,
      );
      final restored = DeviceInfo.fromJson(noVersion.toJson());
      expect(restored.appVersion, isNull);
    });

    test('fromJson defaults platform to "other" when absent', () {
      final json = device.toJson()..remove('platform');
      final restored = DeviceInfo.fromJson(json);
      expect(restored.platform, 'other');
    });

    test('isOnline: true when lastSeen is now', () {
      expect(device.isOnline, isTrue);
    });

    test('isOnline: false when lastSeen is 3 minutes ago', () {
      final old = device.copyWith(
          lastSeen: now.subtract(const Duration(minutes: 3)));
      expect(old.isOnline, isFalse);
    });

    test('isRecent: true when lastSeen is 5 minutes ago', () {
      final recent = device.copyWith(
          lastSeen: now.subtract(const Duration(minutes: 5)));
      expect(recent.isRecent, isTrue);
    });

    test('isRecent: false when lastSeen is 11 minutes ago', () {
      final stale = device.copyWith(
          lastSeen: now.subtract(const Duration(minutes: 11)));
      expect(stale.isRecent, isFalse);
    });

    test('copyWith updates only specified fields', () {
      final newIp = device.copyWith(ipAddress: '10.0.0.99');
      expect(newIp.ipAddress, '10.0.0.99');
      expect(newIp.deviceName, device.deviceName); // unchanged
      expect(newIp.port, device.port); // unchanged
    });
  });

  // ────────────────────────────────────────────────────────────
  // DeletedRecord
  // ────────────────────────────────────────────────────────────
  group('DeletedRecord', () {
    final ts = DateTime.utc(2025, 6, 1, 12, 0, 0);
    final record = DeletedRecord(
      id: 'del-abc',
      entityType: 'item',
      entityId: 'item-001',
      deletedAt: ts,
      deviceId: 'dev-002',
    );

    test('toJson / fromJson round-trip', () {
      final restored = DeletedRecord.fromJson(record.toJson());
      expect(restored.id, 'del-abc');
      expect(restored.entityType, 'item');
      expect(restored.entityId, 'item-001');
      expect(restored.deletedAt.toUtc(), ts);
      expect(restored.deviceId, 'dev-002');
    });

    test('toJsonString / fromJsonString round-trip', () {
      final s = record.toJsonString();
      expect(DeletedRecord.fromJsonString(s).entityId, 'item-001');
    });

    test('supports different entity types', () {
      for (final type in ['item', 'room', 'floor', 'user']) {
        final r = DeletedRecord(
          id: 'id',
          entityType: type,
          entityId: 'eid',
          deletedAt: ts,
          deviceId: 'dev',
        );
        expect(DeletedRecord.fromJson(r.toJson()).entityType, type);
      }
    });
  });

  // ────────────────────────────────────────────────────────────
  // SyncConflict – diffedFields
  // ────────────────────────────────────────────────────────────
  group('SyncConflict', () {
    final now = DateTime.now();

    SyncConflict makeConflict({
      Map<String, dynamic>? local,
      Map<String, dynamic>? remote,
    }) =>
        SyncConflict(
          id: 'conflict-1',
          entityType: 'item',
          entityId: 'item-42',
          entityName: 'Olive Oil',
          localVersion: local ?? {'name': 'Olive Oil', 'quantity': 2},
          remoteVersion: remote ?? {'name': 'Olive Oil', 'quantity': 5},
          localUpdatedAt: now.subtract(const Duration(minutes: 3)),
          remoteUpdatedAt: now.subtract(const Duration(minutes: 1)),
          remoteDeviceId: 'dev-remote',
          remoteDeviceName: 'Living Room Tablet',
          detectedAt: now,
        );

    test('toJson / fromJson round-trip', () {
      final c = makeConflict();
      final restored = SyncConflict.fromJson(c.toJson());

      expect(restored.id, 'conflict-1');
      expect(restored.entityType, 'item');
      expect(restored.entityId, 'item-42');
      expect(restored.entityName, 'Olive Oil');
      expect(restored.remoteDeviceName, 'Living Room Tablet');
      expect(restored.localVersion['quantity'], 2);
      expect(restored.remoteVersion['quantity'], 5);
    });

    test('toJsonString / fromJsonString round-trip', () {
      final c = makeConflict();
      final restored = SyncConflict.fromJsonString(c.toJsonString());
      expect(restored.entityId, 'item-42');
    });

    test('diffedFields returns changed keys', () {
      final c = makeConflict(
        local: {'name': 'Olive Oil', 'quantity': 2, 'category': 'pantry'},
        remote: {'name': 'Olive Oil', 'quantity': 5, 'category': 'pantry'},
      );
      final diff = c.diffedFields;
      expect(diff.containsKey('quantity'), isTrue);
      expect(diff['quantity']!.local, 2);
      expect(diff['quantity']!.remote, 5);
      expect(diff.containsKey('name'), isFalse); // same value
      expect(diff.containsKey('category'), isFalse); // same value
    });

    test('diffedFields excludes ignored metadata keys', () {
      final c = makeConflict(
        local: {
          'name': 'Oil',
          'lastSyncedAt': '2024-01-01',
          'deviceOriginId': 'dev-a',
          'updatedAt': '2024-06-01',
          'createdAt': '2024-01-01',
        },
        remote: {
          'name': 'Oil',
          'lastSyncedAt': '2024-02-01', // differs but ignored
          'deviceOriginId': 'dev-b',    // differs but ignored
          'updatedAt': '2024-07-01',    // differs but ignored
          'createdAt': '2024-02-01',    // differs but ignored
        },
      );
      expect(c.diffedFields, isEmpty);
    });

    test('diffedFields includes keys present in one version only', () {
      final c = makeConflict(
        local: {'name': 'Oil', 'note': 'buy two'},
        remote: {'name': 'Oil'}, // 'note' absent
      );
      final diff = c.diffedFields;
      expect(diff.containsKey('note'), isTrue);
      expect(diff['note']!.local, 'buy two');
      expect(diff['note']!.remote, isNull);
    });

    test('diffedFields is empty when versions are identical', () {
      final same = {'name': 'Sugar', 'quantity': 3};
      final c = makeConflict(local: same, remote: Map.from(same));
      expect(c.diffedFields, isEmpty);
    });
  });

  // ────────────────────────────────────────────────────────────
  // ManifestEntry
  // ────────────────────────────────────────────────────────────
  group('ManifestEntry', () {
    final ts = DateTime.utc(2025, 1, 15, 9, 30);
    final entry = ManifestEntry(id: 'room-77', updatedAt: ts);

    test('toJson / fromJson round-trip', () {
      final restored = ManifestEntry.fromJson(entry.toJson());
      expect(restored.id, 'room-77');
      expect(restored.updatedAt.toUtc(), ts);
    });

    test('updatedAt is stored as ISO 8601', () {
      final json = entry.toJson();
      expect(json['updatedAt'], isA<String>());
      expect(DateTime.tryParse(json['updatedAt'] as String), isNotNull);
    });
  });

  // ────────────────────────────────────────────────────────────
  // SyncManifest
  // ────────────────────────────────────────────────────────────
  group('SyncManifest', () {
    final ts = DateTime.utc(2025, 3, 20, 8, 0);
    final del = DeletedRecord(
      id: 'del-1',
      entityType: 'room',
      entityId: 'room-old',
      deletedAt: ts,
      deviceId: 'dev-src',
    );

    SyncManifest makeManifest() => SyncManifest(
          deviceId: 'dev-src',
          generatedAt: ts,
          items: [ManifestEntry(id: 'i1', updatedAt: ts)],
          rooms: [ManifestEntry(id: 'r1', updatedAt: ts)],
          floors: [],
          users: [ManifestEntry(id: 'u1', updatedAt: ts)],
          activityLogs: [],
          deletedRecords: [del],
        );

    test('toJson / fromJson round-trip', () {
      final m = makeManifest();
      final restored = SyncManifest.fromJson(m.toJson());

      expect(restored.deviceId, 'dev-src');
      expect(restored.generatedAt.toUtc(), ts);
      expect(restored.items.length, 1);
      expect(restored.items.first.id, 'i1');
      expect(restored.rooms.length, 1);
      expect(restored.floors, isEmpty);
      expect(restored.users.length, 1);
      expect(restored.activityLogs, isEmpty);
      expect(restored.deletedRecords.length, 1);
      expect(restored.deletedRecords.first.entityId, 'room-old');
    });

    test('toJsonString / fromJsonString round-trip', () {
      final m = makeManifest();
      final s = m.toJsonString();
      final restored = SyncManifest.fromJsonString(s);
      expect(restored.deviceId, 'dev-src');
      expect(restored.items.first.id, 'i1');
    });

    test('fromJson tolerates missing list keys (treats as empty)', () {
      final json = {
        'deviceId': 'dev-x',
        'generatedAt': ts.toIso8601String(),
        // all entity lists omitted
      };
      final m = SyncManifest.fromJson(json);
      expect(m.items, isEmpty);
      expect(m.rooms, isEmpty);
      expect(m.deletedRecords, isEmpty);
    });
  });
}
