// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PlayerModelAdapter extends TypeAdapter<PlayerModel> {
  @override
  final int typeId = 10;

  @override
  PlayerModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PlayerModel(
      uid: fields[0] as String,
      username: fields[1] as String,
      email: fields[3] as String,
      createdAt: fields[4] as DateTime?,
      energy: fields[10] == null ? 100.0 : fields[10] as double,
      money: fields[11] as double?,
      trophies: fields[12] == null ? 0 : fields[12] as int,
      sideJobLevel: fields[30] as SideJobLevel,
      isWorking: fields[31] == null ? false : fields[31] as bool,
      workMinutesToday: fields[32] == null ? 0 : fields[32] as int,
      lastWorkDate: fields[33] as DateTime?,
      currentSemester: fields[40] as Semester,
      isSppPaid: fields[41] == null ? false : fields[41] as bool,
      isKrsRegistered: fields[42] == null ? false : fields[42] as bool,
      ipPerSemester: (fields[43] as List?)?.cast<double>(),
      ipkKumulatif: fields[44] == null ? 0.0 : fields[44] as double,
      totalSks: fields[45] == null ? 0 : fields[45] as int,
      isSertifikatS7: fields[46] == null ? false : fields[46] as bool,
      isGraduated: fields[47] == null ? false : fields[47] as bool,
      rewardBonus: fields[61] == null ? 0.0 : fields[61] as double,
      rewardExpiry: fields[62] as DateTime?,
      totalPlayTimeMinutes: fields[71] == null ? 0 : fields[71] as int,
      lastOnlineTime: fields[72] as DateTime?,
      dailyMissionsData: (fields[80] as List?)
          ?.map((dynamic e) => (e as Map).cast<dynamic, dynamic>())
          ?.toList(),
      lastMissionReset: fields[81] as DateTime?,
      answeredTriviaIds: (fields[82] as Map?)?.map((dynamic k, dynamic v) =>
          MapEntry(k as String, (v as List).cast<String>())),
      enabledTriviaCategories: (fields[83] as List?)?.cast<String>(),
      academicProgress: (fields[84] as Map?)?.cast<String, CourseProgress>(),
      lastUpdated: fields[90] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, PlayerModel obj) {
    writer
      ..writeByte(29)
      ..writeByte(0)
      ..write(obj.uid)
      ..writeByte(1)
      ..write(obj.username)
      ..writeByte(3)
      ..write(obj.email)
      ..writeByte(4)
      ..write(obj.createdAt)
      ..writeByte(10)
      ..write(obj.energy)
      ..writeByte(11)
      ..write(obj.money)
      ..writeByte(12)
      ..write(obj.trophies)
      ..writeByte(30)
      ..write(obj.sideJobLevel)
      ..writeByte(31)
      ..write(obj.isWorking)
      ..writeByte(32)
      ..write(obj.workMinutesToday)
      ..writeByte(33)
      ..write(obj.lastWorkDate)
      ..writeByte(40)
      ..write(obj.currentSemester)
      ..writeByte(41)
      ..write(obj.isSppPaid)
      ..writeByte(42)
      ..write(obj.isKrsRegistered)
      ..writeByte(43)
      ..write(obj.ipPerSemester)
      ..writeByte(44)
      ..write(obj.ipkKumulatif)
      ..writeByte(45)
      ..write(obj.totalSks)
      ..writeByte(46)
      ..write(obj.isSertifikatS7)
      ..writeByte(47)
      ..write(obj.isGraduated)
      ..writeByte(61)
      ..write(obj.rewardBonus)
      ..writeByte(62)
      ..write(obj.rewardExpiry)
      ..writeByte(71)
      ..write(obj.totalPlayTimeMinutes)
      ..writeByte(72)
      ..write(obj.lastOnlineTime)
      ..writeByte(80)
      ..write(obj.dailyMissionsData)
      ..writeByte(81)
      ..write(obj.lastMissionReset)
      ..writeByte(82)
      ..write(obj.answeredTriviaIds)
      ..writeByte(83)
      ..write(obj.enabledTriviaCategories)
      ..writeByte(84)
      ..write(obj.academicProgress)
      ..writeByte(90)
      ..write(obj.lastUpdated);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayerModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class PlayerStatsAdapter extends TypeAdapter<PlayerStats> {
  @override
  final int typeId = 11;

  @override
  PlayerStats read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PlayerStats(
      energy: fields[0] == null ? 100.0 : fields[0] as double,
      money: fields[1] as double,
      trophies: fields[2] == null ? 0 : fields[2] as int,
      rewardBonus: fields[5] == null ? 0.0 : fields[5] as double,
      rewardExpiry: fields[6] as DateTime?,
      totalPlayTimeMinutes: fields[8] == null ? 0 : fields[8] as int,
      lastOnlineTime: fields[9] as DateTime?,
      answeredTriviaIds: (fields[10] as Map?)?.map((dynamic k, dynamic v) =>
          MapEntry(k as String, (v as List).cast<String>())),
      enabledTriviaCategories: (fields[11] as List?)?.cast<String>(),
      dailyMissionsData: (fields[12] as List?)
          ?.map((dynamic e) => (e as Map).cast<dynamic, dynamic>())
          ?.toList(),
      lastMissionReset: fields[13] as DateTime?,
      lastUpdated: fields[14] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, PlayerStats obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.energy)
      ..writeByte(1)
      ..write(obj.money)
      ..writeByte(2)
      ..write(obj.trophies)
      ..writeByte(5)
      ..write(obj.rewardBonus)
      ..writeByte(6)
      ..write(obj.rewardExpiry)
      ..writeByte(8)
      ..write(obj.totalPlayTimeMinutes)
      ..writeByte(9)
      ..write(obj.lastOnlineTime)
      ..writeByte(10)
      ..write(obj.answeredTriviaIds)
      ..writeByte(11)
      ..write(obj.enabledTriviaCategories)
      ..writeByte(12)
      ..write(obj.dailyMissionsData)
      ..writeByte(13)
      ..write(obj.lastMissionReset)
      ..writeByte(14)
      ..write(obj.lastUpdated);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayerStatsAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class PlayerIdentityAdapter extends TypeAdapter<PlayerIdentity> {
  @override
  final int typeId = 12;

  @override
  PlayerIdentity read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PlayerIdentity(
      uid: fields[0] as String,
      username: fields[1] as String,
      email: fields[2] as String,
      createdAt: fields[3] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, PlayerIdentity obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.uid)
      ..writeByte(1)
      ..write(obj.username)
      ..writeByte(2)
      ..write(obj.email)
      ..writeByte(3)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayerIdentityAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class PlayerCareerAdapter extends TypeAdapter<PlayerCareer> {
  @override
  final int typeId = 13;

  @override
  PlayerCareer read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PlayerCareer(
      sideJobLevel: fields[0] as SideJobLevel,
      isWorking: fields[1] == null ? false : fields[1] as bool,
      workMinutesToday: fields[2] == null ? 0 : fields[2] as int,
      lastWorkDate: fields[3] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, PlayerCareer obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.sideJobLevel)
      ..writeByte(1)
      ..write(obj.isWorking)
      ..writeByte(2)
      ..write(obj.workMinutesToday)
      ..writeByte(3)
      ..write(obj.lastWorkDate);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayerCareerAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class PlayerAcademicRecordAdapter extends TypeAdapter<PlayerAcademicRecord> {
  @override
  final int typeId = 14;

  @override
  PlayerAcademicRecord read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PlayerAcademicRecord(
      currentSemester: fields[0] as Semester,
      isSppPaid: fields[1] == null ? false : fields[1] as bool,
      isKrsRegistered: fields[2] == null ? false : fields[2] as bool,
      ipPerSemester: (fields[3] as List?)?.cast<double>(),
      ipkKumulatif: fields[4] == null ? 0.0 : fields[4] as double,
      totalSks: fields[5] == null ? 0 : fields[5] as int,
      isSertifikatS7: fields[6] == null ? false : fields[6] as bool,
      isGraduated: fields[7] == null ? false : fields[7] as bool,
      academicProgress: (fields[8] as Map?)?.cast<String, CourseProgress>(),
    );
  }

  @override
  void write(BinaryWriter writer, PlayerAcademicRecord obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.currentSemester)
      ..writeByte(1)
      ..write(obj.isSppPaid)
      ..writeByte(2)
      ..write(obj.isKrsRegistered)
      ..writeByte(3)
      ..write(obj.ipPerSemester)
      ..writeByte(4)
      ..write(obj.ipkKumulatif)
      ..writeByte(5)
      ..write(obj.totalSks)
      ..writeByte(6)
      ..write(obj.isSertifikatS7)
      ..writeByte(7)
      ..write(obj.isGraduated)
      ..writeByte(8)
      ..write(obj.academicProgress);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayerAcademicRecordAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
