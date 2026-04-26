import 'package:hive/hive.dart';
part 'shopping_list_item.g.dart';

enum ShoppingListSource { autoQuantityZero, manual }

@HiveType(typeId: 6)
class ShoppingListItem extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String? itemId;

  @HiveField(2)
  String itemName;

  @HiveField(3, defaultValue: 1)
  int quantity;

  @HiveField(4)
  String? note;

  @HiveField(5, defaultValue: false)
  bool isChecked;

  @HiveField(6)
  DateTime addedAt;

  @HiveField(7)
  String addedByUserId;

  @HiveField(8, defaultValue: 1)
  int sourceIndex;

  ShoppingListItem({
    required this.id,
    this.itemId,
    required this.itemName,
    this.quantity = 1,
    this.note,
    this.isChecked = false,
    required this.addedAt,
    required this.addedByUserId,
    this.sourceIndex = 1,
  });

  ShoppingListSource get source => ShoppingListSource.values[sourceIndex];
  set source(ShoppingListSource s) => sourceIndex = s.index;
}
