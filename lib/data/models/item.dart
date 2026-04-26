import 'package:hive/hive.dart';

part 'item.g.dart';

@HiveType(typeId: 3)
class Item extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String roomId;

  @HiveField(2)
  String name;

  @HiveField(3)
  List<String> tags;

  @HiveField(4)
  String? photoPath;

  @HiveField(5)
  DateTime createdAt;

  @HiveField(6)
  DateTime updatedAt;

  @HiveField(7, defaultValue: <String>[])
  List<String> assignedUserIds;

  @HiveField(8, defaultValue: null)
  int? quantity;

  @HiveField(9, defaultValue: null)
  int? minQuantityThreshold;

  @HiveField(10, defaultValue: null)
  DateTime? expiryDate;

  @HiveField(11, defaultValue: null)
  DateTime? purchaseDate;

  @HiveField(12, defaultValue: null)
  DateTime? warrantyExpiryDate;

  @HiveField(13, defaultValue: null)
  double? purchasePrice;

  @HiveField(14, defaultValue: null)
  String? receiptPhotoPath;

  @HiveField(15, defaultValue: null)
  String? serialNumber;

  @HiveField(16, defaultValue: null)
  DateTime? lastSyncedAt;

  @HiveField(17, defaultValue: null)
  String? deviceOriginId;

  Item({
    required this.id,
    required this.roomId,
    required this.name,
    required this.tags,
    this.photoPath,
    required this.createdAt,
    required this.updatedAt,
    this.assignedUserIds = const [],
    this.quantity,
    this.minQuantityThreshold,
    this.expiryDate,
    this.purchaseDate,
    this.warrantyExpiryDate,
    this.purchasePrice,
    this.receiptPhotoPath,
    this.serialNumber,
    this.lastSyncedAt,
    this.deviceOriginId,
  });

  // ── Sync serialisation ───────────────────────────────────
  Map<String, dynamic> toJson() => {
        'id': id,
        'roomId': roomId,
        'name': name,
        'tags': tags,
        'photoPath': photoPath,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'assignedUserIds': assignedUserIds,
        'quantity': quantity,
        'minQuantityThreshold': minQuantityThreshold,
        'expiryDate': expiryDate?.toIso8601String(),
        'purchaseDate': purchaseDate?.toIso8601String(),
        'warrantyExpiryDate': warrantyExpiryDate?.toIso8601String(),
        'purchasePrice': purchasePrice,
        'serialNumber': serialNumber,
        'lastSyncedAt': lastSyncedAt?.toIso8601String(),
        'deviceOriginId': deviceOriginId,
        // photoPath/receiptPhotoPath are local paths — excluded from sync;
        // future improvement: sync photos as base64 or via file transfer
      };

  static Item fromJson(Map<String, dynamic> j) => Item(
        id: j['id'] as String,
        roomId: j['roomId'] as String,
        name: j['name'] as String,
        tags: (j['tags'] as List).cast<String>(),
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
        assignedUserIds:
            (j['assignedUserIds'] as List?)?.cast<String>() ?? [],
        quantity: j['quantity'] as int?,
        minQuantityThreshold: j['minQuantityThreshold'] as int?,
        expiryDate: j['expiryDate'] != null
            ? DateTime.parse(j['expiryDate'] as String)
            : null,
        purchaseDate: j['purchaseDate'] != null
            ? DateTime.parse(j['purchaseDate'] as String)
            : null,
        warrantyExpiryDate: j['warrantyExpiryDate'] != null
            ? DateTime.parse(j['warrantyExpiryDate'] as String)
            : null,
        purchasePrice: (j['purchasePrice'] as num?)?.toDouble(),
        serialNumber: j['serialNumber'] as String?,
        lastSyncedAt: j['lastSyncedAt'] != null
            ? DateTime.parse(j['lastSyncedAt'] as String)
            : null,
        deviceOriginId: j['deviceOriginId'] as String?,
      );
}
