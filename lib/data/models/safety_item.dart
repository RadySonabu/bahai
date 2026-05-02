import 'dart:convert';
import 'package:flutter/material.dart';

enum SafetyCategory {
  fireProtection,
  waterSafety,
  electricalSafety,
  structuralSafety,
  emergencyKit,
  firstAid,
  naturalDisaster,
  documents,
}

extension SafetyCategoryExt on SafetyCategory {
  String get label {
    switch (this) {
      case SafetyCategory.fireProtection:
        return 'Fire Protection';
      case SafetyCategory.waterSafety:
        return 'Water Safety';
      case SafetyCategory.electricalSafety:
        return 'Electrical Safety';
      case SafetyCategory.structuralSafety:
        return 'Structural Safety';
      case SafetyCategory.emergencyKit:
        return 'Emergency Kit';
      case SafetyCategory.firstAid:
        return 'First Aid';
      case SafetyCategory.naturalDisaster:
        return 'Natural Disaster';
      case SafetyCategory.documents:
        return 'Documents';
    }
  }

  IconData get icon {
    switch (this) {
      case SafetyCategory.fireProtection:
        return Icons.local_fire_department_outlined;
      case SafetyCategory.waterSafety:
        return Icons.water_drop_outlined;
      case SafetyCategory.electricalSafety:
        return Icons.electrical_services_outlined;
      case SafetyCategory.structuralSafety:
        return Icons.home_outlined;
      case SafetyCategory.emergencyKit:
        return Icons.backpack_outlined;
      case SafetyCategory.firstAid:
        return Icons.medical_services_outlined;
      case SafetyCategory.naturalDisaster:
        return Icons.storm_outlined;
      case SafetyCategory.documents:
        return Icons.description_outlined;
    }
  }
}

enum SafetyItemType { safetyChecklist, disasterKit }

enum SafetyStatus { ok, needsAttention, expired, missing, notChecked }

extension SafetyStatusExt on SafetyStatus {
  String get label {
    switch (this) {
      case SafetyStatus.ok:
        return 'OK';
      case SafetyStatus.needsAttention:
        return 'Needs Attention';
      case SafetyStatus.expired:
        return 'Expired';
      case SafetyStatus.missing:
        return 'Missing';
      case SafetyStatus.notChecked:
        return 'Not Checked';
    }
  }

  Color get color {
    switch (this) {
      case SafetyStatus.ok:
        return Colors.green;
      case SafetyStatus.needsAttention:
        return Colors.amber;
      case SafetyStatus.expired:
        return Colors.red;
      case SafetyStatus.missing:
        return Colors.red;
      case SafetyStatus.notChecked:
        return Colors.grey;
    }
  }
}

class SafetyItem {
  final String id;
  String name;
  SafetyCategory category;
  SafetyItemType type;
  String? floorId;
  String? roomId;
  SafetyStatus status;
  DateTime? lastCheckedAt;
  DateTime? nextCheckDueAt;
  int? checkIntervalDays;
  DateTime? expiryDate;
  int? quantity;
  String? note;
  String? checkedByUserId;
  final DateTime createdAt;
  DateTime updatedAt;

  SafetyItem({
    required this.id,
    required this.name,
    required this.category,
    required this.type,
    this.floorId,
    this.roomId,
    this.status = SafetyStatus.notChecked,
    this.lastCheckedAt,
    this.nextCheckDueAt,
    this.checkIntervalDays,
    this.expiryDate,
    this.quantity,
    this.note,
    this.checkedByUserId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isCheckOverdue {
    if (nextCheckDueAt == null) return false;
    return nextCheckDueAt!.isBefore(DateTime.now());
  }

  bool get isExpiryOverdue {
    if (expiryDate == null) return false;
    return expiryDate!.isBefore(DateTime.now());
  }

  bool get needsAttention =>
      status == SafetyStatus.needsAttention ||
      status == SafetyStatus.expired ||
      status == SafetyStatus.missing ||
      isCheckOverdue;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category.name,
        'type': type.name,
        'floorId': floorId,
        'roomId': roomId,
        'status': status.name,
        'lastCheckedAt': lastCheckedAt?.toIso8601String(),
        'nextCheckDueAt': nextCheckDueAt?.toIso8601String(),
        'checkIntervalDays': checkIntervalDays,
        'expiryDate': expiryDate?.toIso8601String(),
        'quantity': quantity,
        'note': note,
        'checkedByUserId': checkedByUserId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  static SafetyItem fromJson(Map<String, dynamic> j) => SafetyItem(
        id: j['id'] as String,
        name: j['name'] as String,
        category: SafetyCategory.values.firstWhere(
            (e) => e.name == j['category'],
            orElse: () => SafetyCategory.emergencyKit),
        type: SafetyItemType.values.firstWhere(
            (e) => e.name == j['type'],
            orElse: () => SafetyItemType.safetyChecklist),
        floorId: j['floorId'] as String?,
        roomId: j['roomId'] as String?,
        status: SafetyStatus.values.firstWhere(
            (e) => e.name == j['status'],
            orElse: () => SafetyStatus.notChecked),
        lastCheckedAt: j['lastCheckedAt'] != null
            ? DateTime.parse(j['lastCheckedAt'] as String)
            : null,
        nextCheckDueAt: j['nextCheckDueAt'] != null
            ? DateTime.parse(j['nextCheckDueAt'] as String)
            : null,
        checkIntervalDays: j['checkIntervalDays'] as int?,
        expiryDate: j['expiryDate'] != null
            ? DateTime.parse(j['expiryDate'] as String)
            : null,
        quantity: j['quantity'] as int?,
        note: j['note'] as String?,
        checkedByUserId: j['checkedByUserId'] as String?,
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );

  String toJsonString() => jsonEncode(toJson());
  static SafetyItem fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);
}
