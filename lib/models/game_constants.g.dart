// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'game_constants.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SideJobLevelAdapter extends TypeAdapter<SideJobLevel> {
  @override
  final int typeId = 1;

  @override
  SideJobLevel read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return SideJobLevel.none;
      case 1:
        return SideJobLevel.ojol;
      case 2:
        return SideJobLevel.jualanOnline;
      case 3:
        return SideJobLevel.investasi;
      default:
        return SideJobLevel.none;
    }
  }

  @override
  void write(BinaryWriter writer, SideJobLevel obj) {
    switch (obj) {
      case SideJobLevel.none:
        writer.writeByte(0);
        break;
      case SideJobLevel.ojol:
        writer.writeByte(1);
        break;
      case SideJobLevel.jualanOnline:
        writer.writeByte(2);
        break;
      case SideJobLevel.investasi:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SideJobLevelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SemesterAdapter extends TypeAdapter<Semester> {
  @override
  final int typeId = 2;

  @override
  Semester read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 7:
        return Semester.s0;
      case 0:
        return Semester.s1;
      case 1:
        return Semester.s2;
      case 2:
        return Semester.s3;
      case 3:
        return Semester.s4;
      case 4:
        return Semester.s5;
      case 5:
        return Semester.s6;
      case 6:
        return Semester.s7;
      default:
        return Semester.s0;
    }
  }

  @override
  void write(BinaryWriter writer, Semester obj) {
    switch (obj) {
      case Semester.s0:
        writer.writeByte(7);
        break;
      case Semester.s1:
        writer.writeByte(0);
        break;
      case Semester.s2:
        writer.writeByte(1);
        break;
      case Semester.s3:
        writer.writeByte(2);
        break;
      case Semester.s4:
        writer.writeByte(3);
        break;
      case Semester.s5:
        writer.writeByte(4);
        break;
      case Semester.s6:
        writer.writeByte(5);
        break;
      case Semester.s7:
        writer.writeByte(6);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SemesterAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
