// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_task.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class HomeTaskAdapter extends TypeAdapter<HomeTask> {
  @override
  final int typeId = 10;

  @override
  HomeTask read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HomeTask()
      ..id = fields[0] as String
      ..title = fields[1] as String
      ..description = fields[2] as String?
      ..dueDate = fields[3] as DateTime?
      ..assignedUserId = fields[4] as String?
      ..statusIndex = fields[5] as int
      ..createdAt = fields[6] as DateTime
      ..createdByUserId = fields[7] as String?
      ..priorityIndex = fields[8] == null ? 1 : fields[8] as int
      ..completedAt = fields[9] as DateTime?;
  }

  @override
  void write(BinaryWriter writer, HomeTask obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.dueDate)
      ..writeByte(4)
      ..write(obj.assignedUserId)
      ..writeByte(5)
      ..write(obj.statusIndex)
      ..writeByte(6)
      ..write(obj.createdAt)
      ..writeByte(7)
      ..write(obj.createdByUserId)
      ..writeByte(8)
      ..write(obj.priorityIndex)
      ..writeByte(9)
      ..write(obj.completedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeTaskAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
