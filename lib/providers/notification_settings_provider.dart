import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../core/constants/app_constants.dart';

class NotificationSettingsNotifier
    extends Notifier<Map<String, dynamic>> {
  Box get _box => Hive.box(AppConstants.settingsBox);

  @override
  Map<String, dynamic> build() => _load();

  Map<String, dynamic> _load() => {
        'notifyExpiry':
            _box.get(AppConstants.notifyExpiry, defaultValue: true) as bool,
        'expiryDays':
            _box.get(AppConstants.expiryReminderDays, defaultValue: 7) as int,
        'notifyWarranty':
            _box.get(AppConstants.notifyWarranty, defaultValue: true) as bool,
        'notifyLending':
            _box.get(AppConstants.notifyLending, defaultValue: true) as bool,
        'notifyStockAlerts':
            _box.get(AppConstants.notifyStockAlertsKey, defaultValue: true)
                as bool,
        'notifyChores':
            _box.get(AppConstants.notifyChoresKey, defaultValue: true) as bool,
        'notifySafety':
            _box.get(AppConstants.notifySafetyKey, defaultValue: true) as bool,
        'notifyUtilities':
            _box.get(AppConstants.notifyUtilitiesKey, defaultValue: true)
                as bool,
        'notifyUsageSpike':
            _box.get(AppConstants.notifyUsageSpikeKey, defaultValue: true)
                as bool,
      };

  Future<void> setNotifyExpiry(bool v) async {
    await _box.put(AppConstants.notifyExpiry, v);
    state = {...state, 'notifyExpiry': v};
  }

  Future<void> setExpiryDays(int v) async {
    await _box.put(AppConstants.expiryReminderDays, v);
    state = {...state, 'expiryDays': v};
  }

  Future<void> setNotifyWarranty(bool v) async {
    await _box.put(AppConstants.notifyWarranty, v);
    state = {...state, 'notifyWarranty': v};
  }

  Future<void> setNotifyLending(bool v) async {
    await _box.put(AppConstants.notifyLending, v);
    state = {...state, 'notifyLending': v};
  }

  Future<void> setNotifyStockAlerts(bool v) async {
    await _box.put(AppConstants.notifyStockAlertsKey, v);
    state = {...state, 'notifyStockAlerts': v};
  }

  Future<void> setNotifyChores(bool v) async {
    await _box.put(AppConstants.notifyChoresKey, v);
    state = {...state, 'notifyChores': v};
  }

  Future<void> setNotifySafety(bool v) async {
    await _box.put(AppConstants.notifySafetyKey, v);
    state = {...state, 'notifySafety': v};
  }

  Future<void> setNotifyUtilities(bool v) async {
    await _box.put(AppConstants.notifyUtilitiesKey, v);
    state = {...state, 'notifyUtilities': v};
  }

  Future<void> setNotifyUsageSpike(bool v) async {
    await _box.put(AppConstants.notifyUsageSpikeKey, v);
    state = {...state, 'notifyUsageSpike': v};
  }
}

final notificationSettingsProvider = NotifierProvider<
    NotificationSettingsNotifier, Map<String, dynamic>>(
  NotificationSettingsNotifier.new,
);
