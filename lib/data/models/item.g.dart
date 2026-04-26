// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'item.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ItemAdapter extends TypeAdapter<Item> {
  @override
  final int typeId = 3;

  @override
  Item read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Item(
      id: fields[0] as String,
      roomId: fields[1] as String,
      name: fields[2] as String,
      tags: (fields[3] as List).cast<String>(),
      photoPath: fields[4] as String?,
      createdAt: fields[5] as DateTime,
      updatedAt: fields[6] as DateTime,
      assignedUserIds:
          fields[7] == null ? [] : (fields[7] as List).cast<String>(),
      quantity: fields[8] as int?,
      minQuantityThreshold: fields[9] as int?,
      expiryDate: fields[10] as DateTime?,
      purchaseDate: fields[11] as DateTime?,
      warrantyExpiryDate: fields[12] as DateTime?,
      purchasePrice: fields[13] as double?,
      receiptPhotoPath: fields[14] as String?,
      serialNumber: fields[15] as String?,
      lastSyncedAt: fields[16] as DateTime?,
      deviceOriginId: fields[17] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, Item obj) {
    writer
      ..writeByte(18)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.roomId)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.tags)
      ..writeByte(4)
      ..write(obj.photoPath)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.updatedAt)
      ..writeByte(7)
      ..write(obj.assignedUserIds)
      ..writeByte(8)
      ..write(obj.quantity)
      ..writeByte(9)
      ..write(obj.minQuantityThreshold)
      ..writeByte(10)
      ..write(obj.expiryDate)
      ..writeByte(11)
      ..write(obj.purchaseDate)
      ..writeByte(12)
      ..write(obj.warrantyExpiryDate)
      ..writeByte(13)
      ..write(obj.purchasePrice)
      ..writeByte(14)
      ..write(obj.receiptPhotoPath)
      ..writeByte(15)
      ..write(obj.serialNumber)
      ..writeByte(16)
      ..write(obj.lastSyncedAt)
      ..writeByte(17)
      ..write(obj.deviceOriginId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
