// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lending_entry.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class LendingEntryAdapter extends TypeAdapter<LendingEntry> {
  @override
  final int typeId = 7;

  @override
  LendingEntry read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return LendingEntry(
      id: fields[0] as String,
      itemId: fields[1] as String?,
      itemName: fields[2] as String,
      borrowerName: fields[3] as String,
      borrowerContact: fields[4] as String?,
      lentDate: fields[5] as DateTime,
      dueDate: fields[6] as DateTime?,
      photoPath: fields[7] as String?,
      isReturned: fields[8] == null ? false : fields[8] as bool,
      returnedDate: fields[9] as DateTime?,
      note: fields[10] as String?,
      lentByUserId: fields[11] as String,
    );
  }

  @override
  void write(BinaryWriter writer, LendingEntry obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.itemId)
      ..writeByte(2)
      ..write(obj.itemName)
      ..writeByte(3)
      ..write(obj.borrowerName)
      ..writeByte(4)
      ..write(obj.borrowerContact)
      ..writeByte(5)
      ..write(obj.lentDate)
      ..writeByte(6)
      ..write(obj.dueDate)
      ..writeByte(7)
      ..write(obj.photoPath)
      ..writeByte(8)
      ..write(obj.isReturned)
      ..writeByte(9)
      ..write(obj.returnedDate)
      ..writeByte(10)
      ..write(obj.note)
      ..writeByte(11)
      ..write(obj.lentByUserId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LendingEntryAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
