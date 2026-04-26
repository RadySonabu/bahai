import 'package:hive/hive.dart';

part 'floor.g.dart';

@HiveType(typeId: 1)
class Floor extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  int order;

  @HiveField(3)
  DateTime createdAt;

  @HiveField(4)
  double? altitudeMin;

  @HiveField(5)
  double? altitudeMax;

  @HiveField(6, defaultValue: null)
  DateTime? updatedAt;

  @HiveField(7, defaultValue: null)
  DateTime? lastSyncedAt;

  @HiveField(8, defaultValue: null)
  String? deviceOriginId;

  Floor({
    required this.id,
    required this.name,
    required this.order,
    required this.createdAt,
    this.altitudeMin,
    this.altitudeMax,
    this.updatedAt,
    this.lastSyncedAt,
    this.deviceOriginId,
  });

  bool get isAltitudeCalibrated =>
      altitudeMin != null && altitudeMax != null;

  double? get altitudeMidpoint =>
      isAltitudeCalibrated ? (altitudeMin! + altitudeMax!) / 2 : null;

  bool containsAltitude(double altitude) =>
      isAltitudeCalibrated &&
      altitude >= altitudeMin! &&
      altitude <= altitudeMax!;

  // ── Sync serialisation ───────────────────────────────────
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'order': order,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': (updatedAt ?? createdAt).toIso8601String(),
        'altitudeMin': altitudeMin,
        'altitudeMax': altitudeMax,
        'lastSyncedAt': lastSyncedAt?.toIso8601String(),
        'deviceOriginId': deviceOriginId,
      };

  static Floor fromJson(Map<String, dynamic> j) => Floor(
        id: j['id'] as String,
        name: j['name'] as String,
        order: j['order'] as int,
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: j['updatedAt'] != null
            ? DateTime.parse(j['updatedAt'] as String)
            : null,
        altitudeMin: (j['altitudeMin'] as num?)?.toDouble(),
        altitudeMax: (j['altitudeMax'] as num?)?.toDouble(),
        lastSyncedAt: j['lastSyncedAt'] != null
            ? DateTime.parse(j['lastSyncedAt'] as String)
            : null,
        deviceOriginId: j['deviceOriginId'] as String?,
      );
}
