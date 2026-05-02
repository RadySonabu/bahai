import 'dart:convert';
import 'package:flutter/material.dart';

// ── Enums ──────────────────────────────────────────────────────────────────

enum ManualCategory {
  kitchen,
  laundry,
  climate,
  entertainment,
  furniture,
  tools,
  vehicle,
  other,
}

extension ManualCategoryExt on ManualCategory {
  String get label => switch (this) {
        ManualCategory.kitchen => 'Kitchen',
        ManualCategory.laundry => 'Laundry',
        ManualCategory.climate => 'Climate',
        ManualCategory.entertainment => 'Entertainment',
        ManualCategory.furniture => 'Furniture',
        ManualCategory.tools => 'Tools',
        ManualCategory.vehicle => 'Vehicle',
        ManualCategory.other => 'Other',
      };

  IconData get icon => switch (this) {
        ManualCategory.kitchen => Icons.kitchen,
        ManualCategory.laundry => Icons.local_laundry_service,
        ManualCategory.climate => Icons.ac_unit,
        ManualCategory.entertainment => Icons.tv,
        ManualCategory.furniture => Icons.chair,
        ManualCategory.tools => Icons.build,
        ManualCategory.vehicle => Icons.directions_car,
        ManualCategory.other => Icons.devices_other,
      };
}

enum ManualFileType { pdf, photo }

extension ManualFileTypeExt on ManualFileType {
  String get label => switch (this) {
        ManualFileType.pdf => 'PDF',
        ManualFileType.photo => 'Photo',
      };

  IconData get icon => switch (this) {
        ManualFileType.pdf => Icons.picture_as_pdf,
        ManualFileType.photo => Icons.image_outlined,
      };
}

// ── ManualFile ─────────────────────────────────────────────────────────────

class ManualFile {
  final String id;
  ManualFileType fileType;
  String filePath;
  String fileName;
  int fileSizeBytes;
  final DateTime uploadedAt;

  ManualFile({
    required this.id,
    required this.fileType,
    required this.filePath,
    required this.fileName,
    required this.fileSizeBytes,
    required this.uploadedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileType': fileType.name,
        'filePath': filePath,
        'fileName': fileName,
        'fileSizeBytes': fileSizeBytes,
        'uploadedAt': uploadedAt.toIso8601String(),
      };

  static ManualFile fromJson(Map<String, dynamic> j) => ManualFile(
        id: j['id'] as String,
        fileType: ManualFileType.values
            .firstWhere((e) => e.name == j['fileType']),
        filePath: j['filePath'] as String,
        fileName: j['fileName'] as String,
        fileSizeBytes: j['fileSizeBytes'] as int,
        uploadedAt: DateTime.parse(j['uploadedAt'] as String),
      );

  String get sizeLabel {
    if (fileSizeBytes < 1024) return '${fileSizeBytes}B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)}KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }
}

// ── ManualWebLink ──────────────────────────────────────────────────────────

class ManualWebLink {
  final String id;
  String url;
  String? label;
  final DateTime addedAt;

  ManualWebLink({
    required this.id,
    required this.url,
    this.label,
    required this.addedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'label': label,
        'addedAt': addedAt.toIso8601String(),
      };

  static ManualWebLink fromJson(Map<String, dynamic> j) => ManualWebLink(
        id: j['id'] as String,
        url: j['url'] as String,
        label: j['label'] as String?,
        addedAt: DateTime.parse(j['addedAt'] as String),
      );

  String get displayLabel => label?.isNotEmpty == true ? label! : url;
}

// ── Manual ─────────────────────────────────────────────────────────────────

class Manual {
  final String id;
  String title;
  String? brand;
  String? modelNumber;
  String? linkedItemId;
  ManualCategory category;
  List<ManualFile> files;
  List<ManualWebLink> webLinks;
  DateTime? purchaseDate;
  DateTime? warrantyExpiryDate;
  String? notes;
  List<String> tags;
  final String createdByUserId;
  final DateTime createdAt;
  DateTime updatedAt;

  Manual({
    required this.id,
    required this.title,
    this.brand,
    this.modelNumber,
    this.linkedItemId,
    required this.category,
    List<ManualFile>? files,
    List<ManualWebLink>? webLinks,
    this.purchaseDate,
    this.warrantyExpiryDate,
    this.notes,
    List<String>? tags,
    required this.createdByUserId,
    required this.createdAt,
    required this.updatedAt,
  })  : files = files ?? [],
        webLinks = webLinks ?? [],
        tags = tags ?? [];

  bool get hasWarranty => warrantyExpiryDate != null;

  String? get warrantyStatus {
    if (warrantyExpiryDate == null) return null;
    final now = DateTime.now();
    if (warrantyExpiryDate!.isBefore(now)) return 'expired';
    final daysLeft = warrantyExpiryDate!.difference(now).inDays;
    if (daysLeft <= 30) return 'expiringSoon';
    return 'valid';
  }

  int? get warrantyDaysLeft {
    if (warrantyExpiryDate == null) return null;
    return warrantyExpiryDate!.difference(DateTime.now()).inDays;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'brand': brand,
        'modelNumber': modelNumber,
        'linkedItemId': linkedItemId,
        'category': category.name,
        'files': files.map((f) => f.toJson()).toList(),
        'webLinks': webLinks.map((l) => l.toJson()).toList(),
        'purchaseDate': purchaseDate?.toIso8601String(),
        'warrantyExpiryDate': warrantyExpiryDate?.toIso8601String(),
        'notes': notes,
        'tags': tags,
        'createdByUserId': createdByUserId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  static Manual fromJson(Map<String, dynamic> j) => Manual(
        id: j['id'] as String,
        title: j['title'] as String,
        brand: j['brand'] as String?,
        modelNumber: j['modelNumber'] as String?,
        linkedItemId: j['linkedItemId'] as String?,
        category: ManualCategory.values
            .firstWhere((e) => e.name == j['category']),
        files: (j['files'] as List<dynamic>?)
                ?.map((e) =>
                    ManualFile.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        webLinks: (j['webLinks'] as List<dynamic>?)
                ?.map((e) =>
                    ManualWebLink.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        purchaseDate: j['purchaseDate'] != null
            ? DateTime.parse(j['purchaseDate'] as String)
            : null,
        warrantyExpiryDate: j['warrantyExpiryDate'] != null
            ? DateTime.parse(j['warrantyExpiryDate'] as String)
            : null,
        notes: j['notes'] as String?,
        tags: (j['tags'] as List<dynamic>?)?.cast<String>() ?? [],
        createdByUserId: j['createdByUserId'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );

  String toJsonString() => jsonEncode(toJson());
  static Manual fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);
}
