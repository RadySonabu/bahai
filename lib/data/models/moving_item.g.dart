// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'moving_item.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class MovingItemAdapter extends TypeAdapter<MovingItem> {
  @override
  final int typeId = 9;

  @override
  MovingItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return MovingItem(
      id: fields[0] as String,
      sessionId: fields[1] as String,
      itemId: fields[2] as String?,
      itemName: fields[3] as String,
      roomId: fields[4] as String,
      roomName: fields[5] as String,
      boxName: fields[6] as String?,
      destinationRoom: fields[7] as String?,
      isPacked: fields[8] == null ? false : fields[8] as bool,
      packedAt: fields[9] as DateTime?,
      packedByUserId: fields[10] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, MovingItem obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.sessionId)
      ..writeByte(2)
      ..write(obj.itemId)
      ..writeByte(3)
      ..write(obj.itemName)
      ..writeByte(4)
      ..write(obj.roomId)
      ..writeByte(5)
      ..write(obj.roomName)
      ..writeByte(6)
      ..write(obj.boxName)
      ..writeByte(7)
      ..write(obj.destinationRoom)
      ..writeByte(8)
      ..write(obj.isPacked)
      ..writeByte(9)
      ..write(obj.packedAt)
      ..writeByte(10)
      ..write(obj.packedByUserId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MovingItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
