// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'academic_models.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CourseAdapter extends TypeAdapter<Course> {
  @override
  final int typeId = 20;

  @override
  Course read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Course(
      id: fields[0] as String,
      name: fields[1] as String,
      sks: fields[2] as int,
      semester: fields[7] as int,
      subChapters: (fields[3] as List).cast<SubChapter>(),
      preTestQuestions: (fields[4] as List).cast<AcademicQuestion>(),
      finalExamQuestions: (fields[5] as List).cast<AcademicQuestion>(),
      reviewPdfPath: fields[6] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, Course obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.sks)
      ..writeByte(3)
      ..write(obj.subChapters)
      ..writeByte(4)
      ..write(obj.preTestQuestions)
      ..writeByte(5)
      ..write(obj.finalExamQuestions)
      ..writeByte(6)
      ..write(obj.reviewPdfPath)
      ..writeByte(7)
      ..write(obj.semester);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CourseAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SubChapterAdapter extends TypeAdapter<SubChapter> {
  @override
  final int typeId = 21;

  @override
  SubChapter read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SubChapter(
      id: fields[0] as String,
      title: fields[1] as String,
      content: fields[2] as String,
      quizQuestions: (fields[3] as List).cast<AcademicQuestion>(),
      pdfPath: fields[4] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, SubChapter obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.content)
      ..writeByte(3)
      ..write(obj.quizQuestions)
      ..writeByte(4)
      ..write(obj.pdfPath);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubChapterAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class AcademicQuestionAdapter extends TypeAdapter<AcademicQuestion> {
  @override
  final int typeId = 22;

  @override
  AcademicQuestion read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AcademicQuestion(
      question: fields[0] as String,
      options: (fields[1] as List).cast<String>(),
      correctOptionIndex: fields[2] as int,
    );
  }

  @override
  void write(BinaryWriter writer, AcademicQuestion obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.question)
      ..writeByte(1)
      ..write(obj.options)
      ..writeByte(2)
      ..write(obj.correctOptionIndex);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AcademicQuestionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class QuizAttemptAdapter extends TypeAdapter<QuizAttempt> {
  @override
  final int typeId = 24;

  @override
  QuizAttempt read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return QuizAttempt(
      score: fields[0] as double,
      timestamp: fields[1] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, QuizAttempt obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.score)
      ..writeByte(1)
      ..write(obj.timestamp);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuizAttemptAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CourseProgressAdapter extends TypeAdapter<CourseProgress> {
  @override
  final int typeId = 23;

  @override
  CourseProgress read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CourseProgress(
      isPreTestPassed: fields[0] as bool,
      completedSubChapterIds: (fields[1] as List?)?.cast<String>(),
      quizScores: (fields[2] as Map?)?.cast<String, double>(),
      isCoursePassed: fields[3] as bool,
      isFinalExamPassed: fields[4] as bool,
      finalExamScore: fields[5] as double?,
      quizHistory: (fields[6] as Map?)?.map((dynamic k, dynamic v) =>
          MapEntry(k as String, (v as List).cast<QuizAttempt>())),
      finalExamHistory: (fields[7] as List?)?.cast<QuizAttempt>(),
      preTestScore: fields[8] as double?,
      preTestHistory: (fields[9] as List?)?.cast<QuizAttempt>(),
      isReviewSessionDone: fields[10] as bool,
      isFinalized: fields[11] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, CourseProgress obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.isPreTestPassed)
      ..writeByte(1)
      ..write(obj.completedSubChapterIds)
      ..writeByte(2)
      ..write(obj.quizScores)
      ..writeByte(3)
      ..write(obj.isCoursePassed)
      ..writeByte(4)
      ..write(obj.isFinalExamPassed)
      ..writeByte(5)
      ..write(obj.finalExamScore)
      ..writeByte(6)
      ..write(obj.quizHistory)
      ..writeByte(7)
      ..write(obj.finalExamHistory)
      ..writeByte(8)
      ..write(obj.preTestScore)
      ..writeByte(9)
      ..write(obj.preTestHistory)
      ..writeByte(10)
      ..write(obj.isReviewSessionDone)
      ..writeByte(11)
      ..write(obj.isFinalized);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CourseProgressAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
