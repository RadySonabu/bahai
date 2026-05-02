import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:hive/hive.dart';
import '../core/constants/app_constants.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _channelId = 'homestock_alerts';
  static const _channelName = 'HomeStock Alerts';
  static const _choreChannelId = 'homestock_chores';
  static const _choreChannelName = 'Chore Reminders';
  static const _safetyChannelId = 'homestock_safety';
  static const _safetyChannelName = 'Safety Check Reminders';
  static const _utilityChannelId = 'homestock_utilities';
  static const _utilityChannelName = 'Utility Reminders';

  Future<void> init() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(android: android, iOS: ios);
    await _plugin.initialize(settings);
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          importance: Importance.high,
        ),
      );
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _choreChannelId,
          _choreChannelName,
          importance: Importance.defaultImportance,
        ),
      );
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _safetyChannelId,
          _safetyChannelName,
          importance: Importance.defaultImportance,
        ),
      );
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _utilityChannelId,
          _utilityChannelName,
          importance: Importance.defaultImportance,
        ),
      );
    }
    _initialized = true;
  }

  // Stable integer ID from a string key
  int _id(String key) => key.hashCode.abs() % 2147483647;

  bool get _notifyUtilities =>
      Hive.box(AppConstants.settingsBox)
          .get(AppConstants.notifyUtilitiesKey, defaultValue: true) as bool;

  bool get _notifyUsageSpike =>
      Hive.box(AppConstants.settingsBox)
          .get(AppConstants.notifyUsageSpikeKey, defaultValue: true) as bool;

  bool get _notifyChores =>
      Hive.box(AppConstants.settingsBox)
          .get(AppConstants.notifyChoresKey, defaultValue: true) as bool;

  bool get _notifySafety =>
      Hive.box(AppConstants.settingsBox)
          .get(AppConstants.notifySafetyKey, defaultValue: true) as bool;

  bool get _notifyStockAlerts =>
      Hive.box(AppConstants.settingsBox)
          .get(AppConstants.notifyStockAlertsKey, defaultValue: true) as bool;

  bool get _notifyExpiry =>
      Hive.box(AppConstants.settingsBox)
          .get(AppConstants.notifyExpiry, defaultValue: true) as bool;

  bool get _notifyWarranty =>
      Hive.box(AppConstants.settingsBox)
          .get(AppConstants.notifyWarranty, defaultValue: true) as bool;

  bool get _notifyLending =>
      Hive.box(AppConstants.settingsBox)
          .get(AppConstants.notifyLending, defaultValue: true) as bool;

  int get _expiryDays =>
      Hive.box(AppConstants.settingsBox)
          .get(AppConstants.expiryReminderDays, defaultValue: 7) as int;

  Future<void> scheduleExpiry({
    required String itemId,
    required String itemName,
    required String roomName,
    required DateTime expiryDate,
  }) async {
    if (!_notifyExpiry) return;
    final notifDate = expiryDate.subtract(Duration(days: _expiryDays));
    if (notifDate.isBefore(DateTime.now())) return;
    await _scheduleAt(
      id: _id('${itemId}_expiry'),
      title: 'Expiring soon',
      body: '$itemName in $roomName expires in $_expiryDays days',
      scheduledDate: notifDate,
    );
  }

  Future<void> scheduleWarranty({
    required String itemId,
    required String itemName,
    required DateTime warrantyExpiry,
  }) async {
    if (!_notifyWarranty) return;
    final notifDate = warrantyExpiry.subtract(const Duration(days: 30));
    if (notifDate.isBefore(DateTime.now())) return;
    await _scheduleAt(
      id: _id('${itemId}_warranty'),
      title: 'Warranty expiring',
      body: '$itemName warranty expires in 30 days',
      scheduledDate: notifDate,
    );
  }

  Future<void> scheduleLending({
    required String lendingId,
    required String itemName,
    required String borrowerName,
    required DateTime dueDate,
  }) async {
    if (!_notifyLending) return;
    // Schedule for 9:00 AM on the due date
    final notifDate = DateTime(dueDate.year, dueDate.month, dueDate.day, 9);
    if (notifDate.isBefore(DateTime.now())) return;
    await _scheduleAt(
      id: _id('${lendingId}_due'),
      title: 'Return reminder',
      body: '$itemName lent to $borrowerName is due today',
      scheduledDate: notifDate,
    );
  }

  /// Schedules a chore-due reminder at 9 AM on [dueAt].
  Future<void> scheduleChore({
    required String choreId,
    required String choreName,
    required String assigneeId,
    required DateTime dueAt,
  }) async {
    if (!_notifyChores) return;
    final notifDate =
        DateTime(dueAt.year, dueAt.month, dueAt.day, 9);
    if (notifDate.isBefore(DateTime.now())) return;
    await _scheduleAt(
      id: _id('${choreId}_due'),
      title: 'Chore Due',
      body: '$choreName is due today',
      scheduledDate: notifDate,
      channelId: _choreChannelId,
      channelName: _choreChannelName,
    );
  }

  Future<void> cancelChore(String choreId) async {
    await _plugin.cancel(_id('${choreId}_due'));
  }

  /// Schedules a safety-check reminder at 9 AM on [dueAt].
  Future<void> scheduleSafetyCheck({
    required String itemId,
    required String itemName,
    required DateTime dueAt,
  }) async {
    if (!_notifySafety) return;
    final notifDate =
        DateTime(dueAt.year, dueAt.month, dueAt.day, 9);
    if (notifDate.isBefore(DateTime.now())) return;
    await _scheduleAt(
      id: _id('${itemId}_safety'),
      title: 'Safety Check Due',
      body: '$itemName needs to be checked',
      scheduledDate: notifDate,
      channelId: _safetyChannelId,
      channelName: _safetyChannelName,
    );
  }

  Future<void> cancelSafetyCheck(String itemId) async {
    await _plugin.cancel(_id('${itemId}_safety'));
  }

  /// Schedules a meter reading reminder. Sends a 3-day warning + a
  /// billing-day reminder at 8 AM.
  Future<void> scheduleMeterReading({
    required String meterId,
    required String utilityName,
    required int daysUntilBilling,
    int? billingDay,
  }) async {
    if (!_notifyUtilities) return;
    final now = DateTime.now();
    if (billingDay != null) {
      var billingDate = DateTime(now.year, now.month, billingDay, 8);
      if (billingDate.isBefore(now)) {
        billingDate =
            DateTime(now.year, now.month + 1, billingDay, 8);
      }
      // 3-day warning
      final warnDate = billingDate.subtract(const Duration(days: 3));
      if (warnDate.isAfter(now)) {
        await _scheduleAt(
          id: _id('${meterId}_meter_warn'),
          title: 'Meter Reading Due',
          body:
              'Log your $utilityName meter reading — billing day is in 3 days',
          scheduledDate: warnDate,
          channelId: _utilityChannelId,
          channelName: _utilityChannelName,
        );
      }
      // Billing day reminder
      if (billingDate.isAfter(now)) {
        await _scheduleAt(
          id: _id('${meterId}_meter_due'),
          title: 'Meter Reading Due',
          body: 'Log your $utilityName meter reading today',
          scheduledDate: billingDate,
          channelId: _utilityChannelId,
          channelName: _utilityChannelName,
        );
      }
    }
  }

  Future<void> cancelMeterReading(String meterId) async {
    await _plugin.cancel(_id('${meterId}_meter_warn'));
    await _plugin.cancel(_id('${meterId}_meter_due'));
  }

  Future<void> showUsageSpike({
    required String meterId,
    required String utilityName,
    required double spikePercent,
  }) async {
    if (!_initialized || !_notifyUsageSpike) return;
    try {
      await _plugin.show(
        _id('${meterId}_spike'),
        'High $utilityName Usage Detected',
        'Your $utilityName consumption this period is '
            '${spikePercent.toStringAsFixed(0)}% above your average',
        NotificationDetails(
          android: const AndroidNotificationDetails(
            _utilityChannelId,
            _utilityChannelName,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('NotificationService: spike notification failed: $e');
    }
  }

  Future<void> cancelExpiry(String itemId) async {
    await _plugin.cancel(_id('${itemId}_expiry'));
  }

  Future<void> cancelWarranty(String itemId) async {
    await _plugin.cancel(_id('${itemId}_warranty'));
  }

  Future<void> cancelLending(String lendingId) async {
    await _plugin.cancel(_id('${lendingId}_due'));
  }

  /// Shows an immediate "out of stock" push notification.
  Future<void> showOutOfStock({
    required String itemId,
    required String itemName,
    required String roomName,
  }) async {
    if (!_initialized || !_notifyStockAlerts) return;
    try {
      final body = roomName.isNotEmpty
          ? '$itemName in $roomName is out of stock'
          : '$itemName is out of stock';
      await _plugin.show(
        _id('${itemId}_outofstock'),
        'Out of Stock',
        body,
        NotificationDetails(
          android: const AndroidNotificationDetails(
            _channelId,
            _channelName,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: '/item/$itemId',
      );
    } catch (e) {
      debugPrint('NotificationService: out-of-stock notification failed: $e');
    }
  }

  /// Shows an immediate notification about unresolved sync conflicts.
  Future<void> showSyncConflict(int count) async {
    if (!_initialized) return;
    try {
      await _plugin.show(
        _id('sync_conflict'),
        'Sync Conflict Detected',
        '$count item${count == 1 ? '' : 's'} have conflicting changes — tap to resolve',
        NotificationDetails(
          android: const AndroidNotificationDetails(
            _channelId,
            _channelName,
            importance: Importance.high,
            priority: Priority.high,
            ongoing: false,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: '/sync/conflicts',
      );
    } catch (e) {
      debugPrint('NotificationService: sync conflict notification failed: $e');
    }
  }

  Future<void> _scheduleAt({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? channelId,
    String? channelName,
  }) async {
    try {
      final cId = channelId ?? _channelId;
      final cName = channelName ?? _channelName;
      final tzDate = tz.TZDateTime.from(scheduledDate, tz.local);
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzDate,
        NotificationDetails(
          android: AndroidNotificationDetails(
            cId,
            cName,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('NotificationService: failed to schedule: $e');
    }
  }
}
