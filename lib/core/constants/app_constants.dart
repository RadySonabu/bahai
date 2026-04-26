class AppConstants {
  static const String appName = 'HomeStock';
  static const String version = '1.0.0';

  // Hive boxes
  static const String floorsBox = 'floors';
  static const String roomsBox = 'rooms';
  static const String itemsBox = 'items';
  static const String hierarchyBox = 'hierarchy_levels';
  static const String usersBox = 'users';
  static const String settingsBox = 'settings';

  // Settings keys
  static const String seedDataKey = 'seed_initialized';
  static const String altitudeEnabledKey = 'altitude_enabled';
  static const String activityLogBox = 'activity_logs';
  static const String currentUserIdKey = 'current_user_id';
  static const String onboardingCompleteKey = 'onboarding_complete';

  // New Hive boxes
  static const String shoppingListBox = 'shopping_list';
  static const String lendingBox = 'lending_entries';
  static const String movingSessionBox = 'moving_sessions';
  static const String movingItemBox = 'moving_items';

  // Item field settings keys
  static const String fieldQuantity = 'field_quantity';
  static const String fieldExpiryDate = 'field_expiry_date';
  static const String fieldPurchaseDate = 'field_purchase_date';
  static const String fieldPurchasePrice = 'field_purchase_price';
  static const String fieldSerialNumber = 'field_serial_number';
  static const String fieldReceiptPhoto = 'field_receipt_photo';
  static const String fieldWarrantyExpiry = 'field_warranty_expiry';

  // Notification settings keys
  static const String notifyExpiry = 'notify_expiry';
  static const String expiryReminderDays = 'expiry_reminder_days';
  static const String notifyWarranty = 'notify_warranty';
  static const String notifyLending = 'notify_lending';

  // Home Tasks
  static const String homeTaskBox = 'home_tasks';

  // ── LAN Sync ──────────────────────────────────────────────
  // Hive boxes (all Box<String> — values are JSON-encoded)
  static const String knownDevicesBox = 'known_devices';
  static const String deletedRecordsBox = 'deleted_records';
  static const String pendingConflictsBox = 'pending_conflicts';

  // Settings keys for sync
  static const String deviceIdKey = 'sync_device_id';
  static const String deviceNameKey = 'sync_device_name';
  static const String householdTokenKey = 'sync_household_token';
  static const String syncIntervalKey = 'sync_interval_minutes';
  static const String serverPortKey = 'sync_server_port';
  static const String lastSyncAtKey = 'sync_last_sync_at';
  static const String syncEnabledKey = 'sync_enabled';

  // Sync defaults
  static const int defaultSyncPort = 47891;
  static const int defaultSyncIntervalMinutes = 5;
  static const String mdnsServiceType = '_homestock._tcp';
  static const String syncTokenHeader = 'X-HomeStock-Token';
  static const String bgSyncTaskName = 'homestock_lan_sync';
}
