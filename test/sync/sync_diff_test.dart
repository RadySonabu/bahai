// test/sync/sync_diff_test.dart
//
// Unit tests for the manifest-diff algorithm used by SyncEngine.
//
// The diff logic (`_computeDiff`) is private, so we replicate it here as a
// pure function and test it in isolation. The implementation must stay in sync
// with SyncEngine._computeDiff, but the logic is trivial enough to duplicate.

import 'package:flutter_test/flutter_test.dart';
import 'package:bahai/data/models/sync/sync_manifest.dart';

// ── Pure replica of SyncEngine._computeDiff (no side-effects, no Hive) ────
//
// Returns IDs present in `source` that are either:
//   • absent from `target`, OR
//   • present in `target` but with an older timestamp
//
List<String> newerIds(
  List<ManifestEntry> source,
  List<ManifestEntry> target,
) {
  final targetMap = {for (final e in target) e.id: e.updatedAt};
  return source
      .where((e) {
        final targetTs = targetMap[e.id];
        return targetTs == null || e.updatedAt.isAfter(targetTs);
      })
      .map((e) => e.id)
      .toList();
}

// ── Pure replica of conflict detection predicate ─────────────────────────
//
// A conflict occurs when:
//   • The entity already exists locally, AND
//   • Both the local and remote sides were updated AFTER the last sync time
//
bool isConflict({
  required DateTime? localUpdatedAt,
  required DateTime? remoteUpdatedAt,
  required DateTime? lastSyncTime,
}) {
  if (localUpdatedAt == null || remoteUpdatedAt == null) return false;
  if (lastSyncTime == null) return false;
  return localUpdatedAt.isAfter(lastSyncTime) &&
      remoteUpdatedAt.isAfter(lastSyncTime);
}

void main() {
  // ────────────────────────────────────────────────────────────
  // newerIds (manifest diff)
  // ────────────────────────────────────────────────────────────
  group('newerIds — manifest diff algorithm', () {
    final t0 = DateTime.utc(2025, 1, 1, 0, 0, 0);       // epoch
    final t1 = DateTime.utc(2025, 1, 1, 12, 0, 0);      // later
    final t2 = DateTime.utc(2025, 1, 2, 0, 0, 0);       // even later

    test('returns all source IDs when target is empty', () {
      final source = [
        ManifestEntry(id: 'a', updatedAt: t0),
        ManifestEntry(id: 'b', updatedAt: t1),
      ];
      final result = newerIds(source, []);
      expect(result, unorderedEquals(['a', 'b']));
    });

    test('returns empty when source is empty', () {
      final target = [ManifestEntry(id: 'a', updatedAt: t0)];
      expect(newerIds([], target), isEmpty);
    });

    test('returns IDs absent from target', () {
      final source = [
        ManifestEntry(id: 'a', updatedAt: t0),
        ManifestEntry(id: 'b', updatedAt: t0),
      ];
      final target = [ManifestEntry(id: 'a', updatedAt: t0)];
      expect(newerIds(source, target), equals(['b']));
    });

    test('returns IDs where source is newer than target', () {
      final source = [
        ManifestEntry(id: 'a', updatedAt: t2), // newer
        ManifestEntry(id: 'b', updatedAt: t0), // same age
      ];
      final target = [
        ManifestEntry(id: 'a', updatedAt: t1), // older than source
        ManifestEntry(id: 'b', updatedAt: t0), // same
      ];
      expect(newerIds(source, target), equals(['a']));
    });

    test('excludes IDs where source is older than target', () {
      final source = [ManifestEntry(id: 'x', updatedAt: t0)];
      final target = [ManifestEntry(id: 'x', updatedAt: t2)]; // newer
      expect(newerIds(source, target), isEmpty);
    });

    test('excludes IDs with identical timestamps', () {
      final source = [ManifestEntry(id: 'z', updatedAt: t1)];
      final target = [ManifestEntry(id: 'z', updatedAt: t1)]; // same
      expect(newerIds(source, target), isEmpty);
    });

    test('mixed case: absent + newer + same + older', () {
      final source = [
        ManifestEntry(id: 'new-only', updatedAt: t0),   // absent from target
        ManifestEntry(id: 'newer', updatedAt: t2),       // source newer
        ManifestEntry(id: 'same', updatedAt: t1),        // same ts
        ManifestEntry(id: 'older', updatedAt: t0),       // source older
      ];
      final target = [
        ManifestEntry(id: 'newer', updatedAt: t1),
        ManifestEntry(id: 'same', updatedAt: t1),
        ManifestEntry(id: 'older', updatedAt: t2),
      ];
      expect(
        newerIds(source, target),
        unorderedEquals(['new-only', 'newer']),
      );
    });

    test('handles large lists efficiently (order not required)', () {
      const n = 1000;
      final source = List.generate(
          n, (i) => ManifestEntry(id: 'id-$i', updatedAt: t1));
      final target = List.generate(
          n ~/ 2, (i) => ManifestEntry(id: 'id-$i', updatedAt: t1));
      final result = newerIds(source, target);
      // Only the second half (ids 500-999) should be missing from target
      expect(result.length, n ~/ 2);
    });
  });

  // ────────────────────────────────────────────────────────────
  // isConflict — conflict detection predicate
  // ────────────────────────────────────────────────────────────
  group('isConflict — conflict detection predicate', () {
    final lastSync = DateTime.utc(2025, 6, 1, 12, 0, 0);
    final beforeSync = lastSync.subtract(const Duration(hours: 1));
    final afterSync = lastSync.add(const Duration(hours: 1));

    test('conflict: both modified after lastSync', () {
      expect(isConflict(
        localUpdatedAt: afterSync,
        remoteUpdatedAt: afterSync,
        lastSyncTime: lastSync,
      ), isTrue);
    });

    test('no conflict: only local modified after lastSync', () {
      expect(isConflict(
        localUpdatedAt: afterSync,
        remoteUpdatedAt: beforeSync,
        lastSyncTime: lastSync,
      ), isFalse);
    });

    test('no conflict: only remote modified after lastSync', () {
      expect(isConflict(
        localUpdatedAt: beforeSync,
        remoteUpdatedAt: afterSync,
        lastSyncTime: lastSync,
      ), isFalse);
    });

    test('no conflict: both modified before lastSync', () {
      expect(isConflict(
        localUpdatedAt: beforeSync,
        remoteUpdatedAt: beforeSync,
        lastSyncTime: lastSync,
      ), isFalse);
    });

    test('no conflict: lastSyncTime is null (first sync)', () {
      expect(isConflict(
        localUpdatedAt: afterSync,
        remoteUpdatedAt: afterSync,
        lastSyncTime: null,
      ), isFalse);
    });

    test('no conflict: localUpdatedAt is null', () {
      expect(isConflict(
        localUpdatedAt: null,
        remoteUpdatedAt: afterSync,
        lastSyncTime: lastSync,
      ), isFalse);
    });

    test('no conflict: timestamps exactly equal to lastSync (not after)', () {
      expect(isConflict(
        localUpdatedAt: lastSync, // not AFTER, just equal
        remoteUpdatedAt: afterSync,
        lastSyncTime: lastSync,
      ), isFalse);
    });
  });

  // ────────────────────────────────────────────────────────────
  // URL query string building (data fetch URL format)
  // ────────────────────────────────────────────────────────────
  group('_buildDataUrl logic', () {
    // Replicate _buildDataUrl from SyncEngine
    String buildDataUrl(String base, List<String> itemIds,
        List<String> roomIds, List<String> floorIds) {
      final q = <String>[];
      if (itemIds.isNotEmpty) q.add('itemIds=${itemIds.join(',')}');
      if (roomIds.isNotEmpty) q.add('roomIds=${roomIds.join(',')}');
      if (floorIds.isNotEmpty) q.add('floorIds=${floorIds.join(',')}');
      return '$base/sync/data?${q.join('&')}';
    }

    test('produces correct URL for single entity type', () {
      final url = buildDataUrl('http://10.0.0.1:47891', ['i1', 'i2'], [], []);
      expect(url, 'http://10.0.0.1:47891/sync/data?itemIds=i1,i2');
    });

    test('combines multiple entity types with &', () {
      final url = buildDataUrl(
          'http://host:47891', ['i1'], ['r1', 'r2'], ['f1']);
      expect(url, contains('itemIds=i1'));
      expect(url, contains('roomIds=r1,r2'));
      expect(url, contains('floorIds=f1'));
    });

    test('omits empty entity types', () {
      final url = buildDataUrl('http://host:47891', [], ['r1'], []);
      expect(url, isNot(contains('itemIds')));
      expect(url, isNot(contains('floorIds')));
      expect(url, contains('roomIds=r1'));
    });

    test('empty URL still has correct base', () {
      final url = buildDataUrl('http://host:47891', [], [], []);
      expect(url, 'http://host:47891/sync/data?');
    });
  });
}
