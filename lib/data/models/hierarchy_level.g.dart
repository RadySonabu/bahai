// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hierarchy_level.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class HierarchyLevelAdapter extends TypeAdapter<HierarchyLevel> {
  @override
  final int typeId = 0;

  @override
  HierarchyLevel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HierarchyLevel(
      id: fields[0] as String,
      name: fields[1] as String,
      order: fields[2] as int,
      isActive: fields[3] as bool,
      isLocked: fields[4] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, HierarchyLevel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.order)
      ..writeByte(3)
      ..write(obj.isActive)
      ..writeByte(4)
      ..write(obj.isLocked);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HierarchyLevelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
