import 'package:hive/hive.dart';

@HiveType(typeId: 1)
class CategoryEntity extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String name;

  @HiveField(2)
  late String icon;

  @HiveField(3)
  late List<String> words;

  @HiveField(4)
  late String? description;

  @HiveField(5)
  late String? color;

  @HiveField(6)
  late String? gradientEnd;

  @HiveField(7)
  late bool isTrending;

  @HiveField(8)
  late int sortOrder;

  @HiveField(9)
  late bool isAvailable;

  @HiveField(10)
  late bool isCustom;

  @HiveField(11)
  late List<String>? gradient;

  CategoryEntity({
    required this.id,
    required this.name,
    required this.icon,
    required this.words,
    this.description,
    this.color = '#FFC107',
    this.gradientEnd,
    this.gradient,
    this.isTrending = false,
    this.sortOrder = 0,
    this.isAvailable = true,
    this.isCustom = false,
  });
}

class CategoryEntityAdapter extends TypeAdapter<CategoryEntity> {
  @override
  final int typeId = 1;

  @override
  CategoryEntity read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CategoryEntity(
      id: fields[0] as String,
      name: fields[1] as String,
      icon: fields[2] as String,
      words: (fields[3] as List).cast<String>(),
      description: fields[4] as String?,
      color: fields[5] as String?,
      gradientEnd: fields[6] as String?,
      isTrending: fields[7] as bool,
      sortOrder: fields[8] as int,
      isAvailable: fields[9] as bool,
      isCustom: fields[10] as bool,
      gradient: (fields[11] as List?)?.cast<String>(),
    );
  }

  @override
  void write(BinaryWriter writer, CategoryEntity obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.icon)
      ..writeByte(3)
      ..write(obj.words)
      ..writeByte(4)
      ..write(obj.description)
      ..writeByte(5)
      ..write(obj.color)
      ..writeByte(6)
      ..write(obj.gradientEnd)
      ..writeByte(7)
      ..write(obj.isTrending)
      ..writeByte(8)
      ..write(obj.sortOrder)
      ..writeByte(9)
      ..write(obj.isAvailable)
      ..writeByte(10)
      ..write(obj.isCustom)
      ..writeByte(11)
      ..write(obj.gradient);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryEntityAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
