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
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              _channelId,
              _channelName,
              importance: Importance.high,
            ),
          );
    }
    _initialized = true;
  }

  // Stable integer ID from a string key
  int _id(String key) => key.hashCode.abs() % 2147483647;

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

  Future<void> cancelExpiry(String itemId) async {
    await _plugin.cancel(_id('${itemId}_expiry'));
  }

  Future<void> cancelWarranty(String itemId) async {
    await _plugin.cancel(_id('${itemId}_warranty'));
  }

  Future<void> cancelLending(String lendingId) async {
    await _plugin.cancel(_id('${lendingId}_due'));
  }

  Future<void> _scheduleAt({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    try {
      final tzDate = tz.TZDateTime.from(scheduledDate, tz.local);
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzDate,
        NotificationDetails(
          android: const AndroidNotificationDetails(
            _channelId,
            _channelName,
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
