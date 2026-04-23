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

  /// Lower bound of altitude range for this floor (meters above sea level).
  /// Null means this floor has not been calibrated yet.
  @HiveField(4)
  double? altitudeMin;

  /// Upper bound of altitude range for this floor (meters above sea level).
  @HiveField(5)
  double? altitudeMax;

  Floor({
    required this.id,
    required this.name,
    required this.order,
    required this.createdAt,
    this.altitudeMin,
    this.altitudeMax,
  });

  /// True when this floor has a valid calibrated altitude range.
  bool get isAltitudeCalibrated =>
      altitudeMin != null && altitudeMax != null;

  /// Centre of the calibrated range, used for display.
  double? get altitudeMidpoint =>
      isAltitudeCalibrated ? (altitudeMin! + altitudeMax!) / 2 : null;

  /// Returns true if [altitude] falls within this floor's range.
  bool containsAltitude(double altitude) =>
      isAltitudeCalibrated &&
      altitude >= altitudeMin! &&
      altitude <= altitudeMax!;
}
