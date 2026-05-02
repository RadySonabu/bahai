import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/location_history_entry.dart';
import '../data/repositories/location_history_repository.dart';

final locationHistoryRepositoryProvider =
    Provider<LocationHistoryRepository>((_) => LocationHistoryRepository());

/// Loads location history for a single item (newest first).
/// autoDispose so it's freed when the Item Detail screen closes.
final locationHistoryProvider =
    FutureProvider.autoDispose.family<List<LocationHistoryEntry>, String>(
  (ref, itemId) async {
    final repo = ref.read(locationHistoryRepositoryProvider);
    return repo.getByItemId(itemId);
  },
);
