import 'package:hive/hive.dart';
part 'lending_entry.g.dart';

@HiveType(typeId: 7)
class LendingEntry extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String? itemId;

  @HiveField(2)
  String itemName;

  @HiveField(3)
  String borrowerName;

  @HiveField(4)
  String? borrowerContact;

  @HiveField(5)
  DateTime lentDate;

  @HiveField(6)
  DateTime? dueDate;

  @HiveField(7)
  String? photoPath;

  @HiveField(8, defaultValue: false)
  bool isReturned;

  @HiveField(9)
  DateTime? returnedDate;

  @HiveField(10)
  String? note;

  @HiveField(11)
  String lentByUserId;

  LendingEntry({
    required this.id,
    this.itemId,
    required this.itemName,
    required this.borrowerName,
    this.borrowerContact,
    required this.lentDate,
    this.dueDate,
    this.photoPath,
    this.isReturned = false,
    this.returnedDate,
    this.note,
    required this.lentByUserId,
  });
}
