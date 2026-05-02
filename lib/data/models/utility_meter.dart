import 'dart:convert';
import 'package:flutter/material.dart';

// ── Enums ──────────────────────────────────────────────────────────────────

enum UtilityType { electricity, water, gas, internet }

extension UtilityTypeExt on UtilityType {
  String get label => switch (this) {
        UtilityType.electricity => 'Electricity',
        UtilityType.water => 'Water',
        UtilityType.gas => 'Gas',
        UtilityType.internet => 'Internet/Cable',
      };

  String get defaultUnit => switch (this) {
        UtilityType.electricity => 'kWh',
        UtilityType.water => 'm³',
        UtilityType.gas => 'm³',
        UtilityType.internet => 'Mbps',
      };

  IconData get icon => switch (this) {
        UtilityType.electricity => Icons.bolt,
        UtilityType.water => Icons.water_drop,
        UtilityType.gas => Icons.local_fire_department,
        UtilityType.internet => Icons.router,
      };

  Color get color => switch (this) {
        UtilityType.electricity => Colors.amber,
        UtilityType.water => Colors.blue,
        UtilityType.gas => Colors.orange,
        UtilityType.internet => Colors.purple,
      };
}

// ── UtilityMeter ───────────────────────────────────────────────────────────

class UtilityMeter {
  final String id;
  String name;
  UtilityType utilityType;
  String unit;
  String? accountNumber;
  String? provider;
  int? billingDayOfMonth;
  String? meterPhotoPath;
  bool isActive;
  final DateTime createdAt;
  DateTime updatedAt;

  UtilityMeter({
    required this.id,
    required this.name,
    required this.utilityType,
    String? unit,
    this.accountNumber,
    this.provider,
    this.billingDayOfMonth,
    this.meterPhotoPath,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  }) : unit = unit ?? utilityType.defaultUnit;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'utilityType': utilityType.name,
        'unit': unit,
        'accountNumber': accountNumber,
        'provider': provider,
        'billingDayOfMonth': billingDayOfMonth,
        'meterPhotoPath': meterPhotoPath,
        'isActive': isActive,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  static UtilityMeter fromJson(Map<String, dynamic> j) => UtilityMeter(
        id: j['id'] as String,
        name: j['name'] as String,
        utilityType: UtilityType.values
            .firstWhere((e) => e.name == j['utilityType']),
        unit: j['unit'] as String,
        accountNumber: j['accountNumber'] as String?,
        provider: j['provider'] as String?,
        billingDayOfMonth: j['billingDayOfMonth'] as int?,
        meterPhotoPath: j['meterPhotoPath'] as String?,
        isActive: j['isActive'] as bool? ?? true,
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );

  String toJsonString() => jsonEncode(toJson());
  static UtilityMeter fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);

  UtilityMeter copyWith({
    String? name,
    UtilityType? utilityType,
    String? unit,
    String? accountNumber,
    String? provider,
    int? billingDayOfMonth,
    String? meterPhotoPath,
    bool? isActive,
  }) =>
      UtilityMeter(
        id: id,
        name: name ?? this.name,
        utilityType: utilityType ?? this.utilityType,
        unit: unit ?? this.unit,
        accountNumber: accountNumber ?? this.accountNumber,
        provider: provider ?? this.provider,
        billingDayOfMonth: billingDayOfMonth ?? this.billingDayOfMonth,
        meterPhotoPath: meterPhotoPath ?? this.meterPhotoPath,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );
}
