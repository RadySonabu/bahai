// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_log.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ActivityLogAdapter extends TypeAdapter<ActivityLog> {
  @override
  final int typeId = 5;

  @override
  ActivityLog read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ActivityLog(
      id: fields[0] as String,
      userId: fields[1] as String,
      userName: fields[2] as String,
      userAvatarColor: fields[3] as String,
      actionIndex: fields[4] as int,
      entityTypeIndex: fields[5] as int,
      entityId: fields[6] as String,
      entityName: fields[7] as String,
      metadataJson: fields[8] as String,
      timestamp: fields[9] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, ActivityLog obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.userName)
      ..writeByte(3)
      ..write(obj.userAvatarColor)
      ..writeByte(4)
      ..write(obj.actionIndex)
      ..writeByte(5)
      ..write(obj.entityTypeIndex)
      ..writeByte(6)
      ..write(obj.entityId)
      ..writeByte(7)
      ..write(obj.entityName)
      ..writeByte(8)
      ..write(obj.metadataJson)
      ..writeByte(9)
      ..write(obj.timestamp);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ActivityLogAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
