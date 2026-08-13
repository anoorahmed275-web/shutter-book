// GENERATED CODE - manually authored to match hive_generator output
// Regenerate locally with build_runner if you change the model.

part of 'order.dart';

class PipelineStatusAdapter extends TypeAdapter<PipelineStatus> {
  @override
  final int typeId = 10;

  @override
  PipelineStatus read(BinaryReader reader) {
    final index = reader.readByte();
    switch (index) {
      case 0:
        return PipelineStatus.booked;
      case 1:
        return PipelineStatus.shootDone;
      case 2:
        return PipelineStatus.editing;
      case 3:
        return PipelineStatus.ready;
      case 4:
        return PipelineStatus.delivered;
      default:
        return PipelineStatus.booked;
    }
  }

  @override
  void write(BinaryWriter writer, PipelineStatus obj) {
    switch (obj) {
      case PipelineStatus.booked:
        writer.writeByte(0);
        break;
      case PipelineStatus.shootDone:
        writer.writeByte(1);
        break;
      case PipelineStatus.editing:
        writer.writeByte(2);
        break;
      case PipelineStatus.ready:
        writer.writeByte(3);
        break;
      case PipelineStatus.delivered:
        writer.writeByte(4);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PipelineStatusAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class OrderAdapter extends TypeAdapter<Order> {
  @override
  final int typeId = 2;

  @override
  Order read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Order(
      id: fields[0] as String,
      customerId: fields[1] as String,
      eventTypes: (fields[2] as List).cast<String>(),
      eventDate: fields[3] as DateTime,
      venue: fields[4] as String?,
      totalAmount: fields[5] as double,
      advanceAmount: fields[6] as double,
      notes: fields[7] as String?,
      pipelineStatus: fields[8] as PipelineStatus,
      documents: (fields[9] as List?)?.cast<String>(),
      createdAt: fields[10] == null ? null : fields[10] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, Order obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.customerId)
      ..writeByte(2)
      ..write(obj.eventTypes)
      ..writeByte(3)
      ..write(obj.eventDate)
      ..writeByte(4)
      ..write(obj.venue)
      ..writeByte(5)
      ..write(obj.totalAmount)
      ..writeByte(6)
      ..write(obj.advanceAmount)
      ..writeByte(7)
      ..write(obj.notes)
      ..writeByte(8)
      ..write(obj.pipelineStatus)
      ..writeByte(9)
      ..write(obj.documents)
      ..writeByte(10)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
