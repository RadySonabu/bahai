import 'dart:convert';

/// Represents a discovered HomeStock device on the local network.
class DeviceInfo {
  final String deviceId;
  final String deviceName;
  final String platform; // 'android' | 'ios' | 'other'
  final DateTime lastSeen;
  final String ipAddress;
  final int port;
  final String? appVersion;

  const DeviceInfo({
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    required this.lastSeen,
    required this.ipAddress,
    required this.port,
    this.appVersion,
  });

  DeviceInfo copyWith({
    String? ipAddress,
    DateTime? lastSeen,
    String? appVersion,
  }) =>
      DeviceInfo(
        deviceId: deviceId,
        deviceName: deviceName,
        platform: platform,
        lastSeen: lastSeen ?? this.lastSeen,
        ipAddress: ipAddress ?? this.ipAddress,
        port: port,
        appVersion: appVersion ?? this.appVersion,
      );

  Map<String, dynamic> toJson() => {
        'deviceId': deviceId,
        'deviceName': deviceName,
        'platform': platform,
        'lastSeen': lastSeen.toIso8601String(),
        'ipAddress': ipAddress,
        'port': port,
        'appVersion': appVersion,
      };

  static DeviceInfo fromJson(Map<String, dynamic> j) => DeviceInfo(
        deviceId: j['deviceId'] as String,
        deviceName: j['deviceName'] as String,
        platform: j['platform'] as String? ?? 'other',
        lastSeen: DateTime.parse(j['lastSeen'] as String),
        ipAddress: j['ipAddress'] as String,
        port: j['port'] as int,
        appVersion: j['appVersion'] as String?,
      );

  String toJsonString() => jsonEncode(toJson());
  static DeviceInfo fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);

  /// True if last seen within the past 2 minutes.
  bool get isOnline =>
      DateTime.now().difference(lastSeen).inMinutes < 2;

  /// True if last seen within the past 10 minutes.
  bool get isRecent =>
      DateTime.now().difference(lastSeen).inMinutes < 10;
}
