import 'package:hive/hive.dart';
part 'moving_item.g.dart';

@HiveType(typeId: 9)
class MovingItem extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String sessionId;

  @HiveField(2)
  String? itemId;

  @HiveField(3)
  String itemName;

  @HiveField(4)
  String roomId;

  @HiveField(5)
  String roomName;

  @HiveField(6)
  String? boxName;

  @HiveField(7)
  String? destinationRoom;

  @HiveField(8, defaultValue: false)
  bool isPacked;

  @HiveField(9)
  DateTime? packedAt;

  @HiveField(10)
  String? packedByUserId;

  MovingItem({
    required this.id,
    required this.sessionId,
    this.itemId,
    required this.itemName,
    required this.roomId,
    required this.roomName,
    this.boxName,
    this.destinationRoom,
    this.isPacked = false,
    this.packedAt,
    this.packedByUserId,
  });
}
