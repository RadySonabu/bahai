import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../core/constants/app_constants.dart';

enum ItemField {
  quantity,
  expiryDate,
  purchaseDate,
  purchasePrice,
  serialNumber,
  receiptPhoto,
  warrantyExpiry,
}

extension ItemFieldKey on ItemField {
  String get settingsKey {
    switch (this) {
      case ItemField.quantity:
        return AppConstants.fieldQuantity;
      case ItemField.expiryDate:
        return AppConstants.fieldExpiryDate;
      case ItemField.purchaseDate:
        return AppConstants.fieldPurchaseDate;
      case ItemField.purchasePrice:
        return AppConstants.fieldPurchasePrice;
      case ItemField.serialNumber:
        return AppConstants.fieldSerialNumber;
      case ItemField.receiptPhoto:
        return AppConstants.fieldReceiptPhoto;
      case ItemField.warrantyExpiry:
        return AppConstants.fieldWarrantyExpiry;
    }
  }

  String get label {
    switch (this) {
      case ItemField.quantity:
        return 'Quantity';
      case ItemField.expiryDate:
        return 'Expiry Date';
      case ItemField.purchaseDate:
        return 'Purchase Date';
      case ItemField.purchasePrice:
        return 'Purchase Price';
      case ItemField.serialNumber:
        return 'Serial Number';
      case ItemField.receiptPhoto:
        return 'Receipt Photo';
      case ItemField.warrantyExpiry:
        return 'Warranty Expiry';
    }
  }
}

class ItemFieldsNotifier extends Notifier<Set<ItemField>> {
  Box get _box => Hive.box(AppConstants.settingsBox);

  @override
  Set<ItemField> build() {
    return ItemField.values
        .where((f) => _box.get(f.settingsKey, defaultValue: false) as bool)
        .toSet();
  }

  bool isEnabled(ItemField field) => state.contains(field);

  Future<void> toggle(ItemField field) async {
    final enabled = state.contains(field);
    await _box.put(field.settingsKey, !enabled);
    if (enabled) {
      state = {...state}..remove(field);
    } else {
      state = {...state, field};
    }
  }
}

final itemFieldsProvider =
    NotifierProvider<ItemFieldsNotifier, Set<ItemField>>(ItemFieldsNotifier.new);
