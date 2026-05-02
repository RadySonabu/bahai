import 'dart:convert';

class MeterReading {
  final String id;
  final String meterId;
  double readingValue;
  double? previousValue;
  double? consumption;
  String? photoPath;
  String? ocrRawResult;
  double? ocrConfidence;
  bool wasManuallyCorreected;
  double? billingAmount;
  String? note;
  DateTime readingDate;
  final String submittedByUserId;
  final DateTime createdAt;

  MeterReading({
    required this.id,
    required this.meterId,
    required this.readingValue,
    this.previousValue,
    this.consumption,
    this.photoPath,
    this.ocrRawResult,
    this.ocrConfidence,
    this.wasManuallyCorreected = false,
    this.billingAmount,
    this.note,
    required this.readingDate,
    required this.submittedByUserId,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'meterId': meterId,
        'readingValue': readingValue,
        'previousValue': previousValue,
        'consumption': consumption,
        'photoPath': photoPath,
        'ocrRawResult': ocrRawResult,
        'ocrConfidence': ocrConfidence,
        'wasManuallyCorreected': wasManuallyCorreected,
        'billingAmount': billingAmount,
        'note': note,
        'readingDate': readingDate.toIso8601String(),
        'submittedByUserId': submittedByUserId,
        'createdAt': createdAt.toIso8601String(),
      };

  static MeterReading fromJson(Map<String, dynamic> j) => MeterReading(
        id: j['id'] as String,
        meterId: j['meterId'] as String,
        readingValue: (j['readingValue'] as num).toDouble(),
        previousValue: (j['previousValue'] as num?)?.toDouble(),
        consumption: (j['consumption'] as num?)?.toDouble(),
        photoPath: j['photoPath'] as String?,
        ocrRawResult: j['ocrRawResult'] as String?,
        ocrConfidence: (j['ocrConfidence'] as num?)?.toDouble(),
        wasManuallyCorreected:
            j['wasManuallyCorreected'] as bool? ?? false,
        billingAmount: (j['billingAmount'] as num?)?.toDouble(),
        note: j['note'] as String?,
        readingDate: DateTime.parse(j['readingDate'] as String),
        submittedByUserId: j['submittedByUserId'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );

  String toJsonString() => jsonEncode(toJson());
  static MeterReading fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);
}
