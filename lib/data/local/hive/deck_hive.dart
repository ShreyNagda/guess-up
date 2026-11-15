import 'package:hive/hive.dart';

class DeckHive extends HiveObject {
  String id;
  String name;
  String description;
  String icon;
  Map<String, dynamic> gradient;
  bool isAvailable;
  bool isTrending;
  int sortOrder;
  List<String> words;
  int version;
  int? updatedAtMs;
  int? lastSyncedAtMs;

  DeckHive({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.gradient,
    required this.isAvailable,
    required this.isTrending,
    required this.sortOrder,
    required this.words,
    required this.version,
    this.updatedAtMs,
    this.lastSyncedAtMs,
  });
}

class DeckHiveAdapter extends TypeAdapter<DeckHive> {
  static const int adapterTypeId = 30;

  @override
  final int typeId = adapterTypeId;

  @override
  DeckHive read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < fieldCount; i++) {
      fields[reader.readByte()] = reader.read();
    }

    return DeckHive(
      id: (fields[0] as String?) ?? '',
      name: (fields[1] as String?) ?? '',
      description: (fields[2] as String?) ?? '',
      icon: (fields[3] as String?) ?? '',
      gradient:
          ((fields[4] as Map?)?.cast<String, dynamic>()) ?? <String, dynamic>{},
      isAvailable: (fields[5] as bool?) ?? true,
      isTrending: (fields[6] as bool?) ?? false,
      sortOrder: (fields[7] as int?) ?? 0,
      words:
          ((fields[8] as List?)?.map((e) => e.toString()).toList()) ??
          <String>[],
      version: (fields[9] as int?) ?? 1,
      updatedAtMs: fields[10] as int?,
      lastSyncedAtMs: fields[11] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, DeckHive obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.icon)
      ..writeByte(4)
      ..write(obj.gradient)
      ..writeByte(5)
      ..write(obj.isAvailable)
      ..writeByte(6)
      ..write(obj.isTrending)
      ..writeByte(7)
      ..write(obj.sortOrder)
      ..writeByte(8)
      ..write(obj.words)
      ..writeByte(9)
      ..write(obj.version)
      ..writeByte(10)
      ..write(obj.updatedAtMs)
      ..writeByte(11)
      ..write(obj.lastSyncedAtMs);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeckHiveAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;

  @override
  int get hashCode => typeId.hashCode;
}
