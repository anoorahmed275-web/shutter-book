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
        return PipelineStatus.ready;
      case 2:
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
      case PipelineStatus.ready:
        writer.writeByte(1);
        break;
      case PipelineStatus.delivered:
        writer.writeByte(2);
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

class EventItemAdapter extends TypeAdapter<EventItem> {
  @override
  final int typeId = 12;

  @override
  EventItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return EventItem(
      date: fields[0] as DateTime,
      types: (fields[1] as List?)?.cast<String>(),
      services: (fields[2] as List?)?.cast<String>(),
      venue: fields[3] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, EventItem obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.date)
      ..writeByte(1)
      ..write(obj.types)
      ..writeByte(2)
      ..write(obj.services)
      ..writeByte(3)
      ..write(obj.venue);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EventItemAdapter &&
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
      orderCode: fields[11] == null ? '' : fields[11] as String,
      bookingDate: fields[12] as DateTime?,
      services: (fields[13] as List?)?.cast<String>(),
      events: (fields[14] as List?)?.cast<EventItem>(),
      deletedAt: fields[15] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, Order obj) {
    writer
      ..writeByte(16)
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
      ..write(obj.createdAt)
      ..writeByte(11)
      ..write(obj.orderCode)
      ..writeByte(12)
      ..write(obj.bookingDate)
      ..writeByte(13)
      ..write(obj.services)
      ..writeByte(14)
      ..write(obj.events)
      ..writeByte(15)
      ..write(obj.deletedAt);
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
