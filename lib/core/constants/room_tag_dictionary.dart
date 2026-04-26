class RoomTagDictionary {
  static const Map<String, List<String>> _dict = {
    'kitchen': ['appliance', 'pantry', 'counter', 'fridge', 'cabinet', 'cookware'],
    'bedroom': ['clothing', 'furniture', 'bedding', 'storage', 'accessories'],
    'living room': ['furniture', 'electronics', 'decor', 'books', 'remote'],
    'bathroom': ['toiletries', 'medicine', 'cleaning', 'towels'],
    'garage': ['tools', 'vehicle', 'storage', 'equipment'],
    'laundry': ['cleaning', 'appliance', 'supplies'],
  };

  /// Returns suggested tags for a given room name. Case-insensitive partial match.
  static List<String> suggestionsFor(String? roomName) {
    if (roomName == null || roomName.isEmpty) return [];
    final lower = roomName.toLowerCase();
    for (final entry in _dict.entries) {
      if (lower.contains(entry.key)) return entry.value;
    }
    return [];
  }
}
