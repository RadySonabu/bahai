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
}

final notificationSettingsProvider = NotifierProvider<
    NotificationSettingsNotifier, Map<String, dynamic>>(
  NotificationSettingsNotifier.new,
);
