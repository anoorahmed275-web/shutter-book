// GENERATED CODE - manually authored to match hive_generator output.
// Regenerate locally with build_runner if you change the model.

part of 'feedback_entry.dart';

class FeedbackEntryAdapter extends TypeAdapter<FeedbackEntry> {
  @override
  final int typeId = 5;

  @override
  FeedbackEntry read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return FeedbackEntry(
      id: fields[0] as String,
      name: fields[1] as String,
      contact: fields[2] as String,
      subject: fields[3] as String,
      message: fields[4] as String,
      createdAt: fields[5] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, FeedbackEntry obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.contact)
      ..writeByte(3)
      ..write(obj.subject)
      ..writeByte(4)
      ..write(obj.message)
      ..writeByte(5)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeedbackEntryAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
