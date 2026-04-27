import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

part 'academic_models.g.dart';

@HiveType(typeId: 20)
class Course {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final String name;
  
  @HiveField(2)
  final int sks;
  
  @HiveField(3)
  final List<SubChapter> subChapters;

  @HiveField(4)
  final List<AcademicQuestion> preTestQuestions;

  @HiveField(5)
  final List<AcademicQuestion> finalExamQuestions;

  @HiveField(6)
  final String? reviewPdfPath;

  @HiveField(7)
  final int semester;

  Course({
    required this.id,
    required this.name,
    required this.sks,
    required this.semester,
    required this.subChapters,
    this.preTestQuestions = const [],
    this.finalExamQuestions = const [],
    this.reviewPdfPath,
  });

  factory Course.fromMap(Map<String, dynamic> map) {
    return Course(
      id: map['id'],
      name: map['name'],
      sks: map['sks'],
      semester: map['semester'] ?? 1,
      subChapters: (map['subChapters'] as List).map((e) => SubChapter.fromMap(e)).toList(),
      preTestQuestions: (map['preTestQuestions'] as List?)?.map((e) => AcademicQuestion.fromMap(e)).toList() ?? [],
      finalExamQuestions: (map['finalExamQuestions'] as List?)?.map((e) => AcademicQuestion.fromMap(e)).toList() ?? [],
      reviewPdfPath: map['reviewPdfPath'],
    );
  }
}

// ============================================================================
// MODEL: SUB-CHAPTER (Sub-Bab / Materi)
// Unit terkecil pembelajaran yang berisi materi teks, PDF, dan kuis.
// ============================================================================
@HiveType(typeId: 21)
class SubChapter {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final String title;
  
  @HiveField(2)
  final String content;

  @HiveField(3)
  final List<AcademicQuestion> quizQuestions;

  @HiveField(4)
  final String? pdfPath;

  SubChapter({
    required this.id,
    required this.title,
    required this.content,
    required this.quizQuestions,
    this.pdfPath,
  });

  factory SubChapter.fromMap(Map<String, dynamic> map) {
    return SubChapter(
      id: map['id'],
      title: map['title'],
      content: map['content'],
      quizQuestions: (map['quizQuestions'] as List).map((e) => AcademicQuestion.fromMap(e)).toList(),
      pdfPath: map['pdfPath'],
    );
  }
}

// ============================================================================
// MODEL: ACADEMIC QUESTION (Soal Akademik)
// Struktur soal pilihan ganda untuk kuis, pre-test, dan final exam.
// ============================================================================
@HiveType(typeId: 22)
class AcademicQuestion {
  @HiveField(0)
  final String question;
  
  @HiveField(1)
  final List<String> options;
  
  @HiveField(2)
  final int correctOptionIndex;

  AcademicQuestion({
    required this.question,
    required this.options,
    required this.correctOptionIndex,
  });

  factory AcademicQuestion.fromMap(Map<String, dynamic> map) {
    return AcademicQuestion(
      question: map['question'],
      options: List<String>.from(map['options']),
      correctOptionIndex: map['correctOptionIndex'],
    );
  }
}

// ============================================================================
// MODEL: QUIZ ATTEMPT (Riwayat Pengerjaan)
// Menyimpan hasil pengerjaan kuis/ujian beserta timestamp dan enkripsi integritas.
// ============================================================================
@HiveType(typeId: 24)
class QuizAttempt {
  @HiveField(0)
  final double score;
  
  @HiveField(1)
  final DateTime timestamp;

  @HiveField(2)
  final int? durationSeconds;

  @HiveField(3)
  final String? integrityHash;

  @HiveField(4)
  final bool isValid;

  QuizAttempt({
    required this.score,
    required this.timestamp,
    this.durationSeconds,
    this.integrityHash,
    this.isValid = true,
  });

  // SINKRONISASI QUIZ ATTEMPT
  // Mengonversi hasil kuis menjadi format Map. Data ini dikirim ke Firestore
  // sebagai bagian dari riwayat pengerjaan (Sub-Collection).
  Map<String, dynamic> toMap() {
    return {
      'score': score,
      'timestamp': timestamp.toIso8601String(),
      'durationSeconds': durationSeconds,
      'integrityHash': integrityHash,
      'isValid': isValid,
    };
  }

  factory QuizAttempt.fromMap(Map<String, dynamic> map) {
    return QuizAttempt(
      score: (map['score'] as num).toDouble(),
      timestamp: DateTime.parse(map['timestamp']),
      durationSeconds: map['durationSeconds'] as int?,
      integrityHash: map['integrityHash'] as String?,
      isValid: map['isValid'] ?? true,
    );
  }
}

// ============================================================================
// MODEL: COURSE PROGRESS (Progres Akademik Pemain)
// Tracking detail pengerjaan mata kuliah: kuis, ujian, IP, dan riwayat.
// ============================================================================
@HiveType(typeId: 23)
class CourseProgress {
  @HiveField(0)
  bool isPreTestPassed;
  
  @HiveField(1)
  List<String> completedSubChapterIds;
  
  @HiveField(2)
  Map<String, double> quizScores;

  @HiveField(3)
  bool isCoursePassed;

  @HiveField(4)
  bool isFinalExamPassed;

  @HiveField(5)
  double? finalExamScore;

  @HiveField(6)
  Map<String, List<QuizAttempt>> quizHistory;

  @HiveField(7)
  List<QuizAttempt> finalExamHistory;

  @HiveField(8)
  double? preTestScore;

  @HiveField(9)
  List<QuizAttempt> preTestHistory;

  @HiveField(10)
  bool isReviewSessionDone;

  @HiveField(11)
  bool isFinalized;

  CourseProgress({
    this.isPreTestPassed = false,
    List<String>? completedSubChapterIds,
    Map<String, double>? quizScores,
    this.isCoursePassed = false,
    this.isFinalExamPassed = false,
    this.finalExamScore,
    Map<String, List<QuizAttempt>>? quizHistory,
    List<QuizAttempt>? finalExamHistory,
    this.preTestScore,
    List<QuizAttempt>? preTestHistory,
    this.isReviewSessionDone = false,
    this.isFinalized = false,
  }) : 
    completedSubChapterIds = completedSubChapterIds ?? [],
    quizScores = quizScores ?? {},
    quizHistory = quizHistory ?? {},
    finalExamHistory = finalExamHistory ?? [],
    preTestHistory = preTestHistory ?? [];
    
  factory CourseProgress.empty() => CourseProgress();

  // Hitung nilai akhir berdasarkan (Rata-rata Kuis + Ujian Akhir) / 2
  double calculateFinalGrade(Course course) {
    if (course.subChapters.isEmpty) return (finalExamScore ?? 0) * 100;

    double totalQuizScore = 0;
    for (var sub in course.subChapters) {
      totalQuizScore += (quizScores[sub.id] ?? 0);
    }
    double quizAvg = totalQuizScore / course.subChapters.length;

    double combined = (quizAvg + (finalExamScore ?? 0)) / 2.0;

    return combined * 100;
  }

  String getLetterGrade(double scorePercentage) {
    double score = scorePercentage / 100;
    if (score >= 0.8) return 'A';
    if (score >= 0.75) return 'A-';
    if (score >= 0.7) return 'B+';
    if (score >= 0.65) return 'B';
    if (score >= 0.6) return 'B-';
    if (score >= 0.55) return 'C+';
    if (score >= 0.5) return 'C';
    if (score >= 0.4) return 'D';
    return 'E';
  }

  double getGradePoint(double scorePercentage) {
    double score = scorePercentage / 100;
    if (score >= 0.8) return 4.0;
    if (score >= 0.75) return 3.75;
    if (score >= 0.7) return 3.5;
    if (score >= 0.65) return 3.0;
    if (score >= 0.6) return 2.75;
    if (score >= 0.55) return 2.5;
    if (score >= 0.5) return 2.25;
    if (score >= 0.4) return 2.0;
    return 0.0;
  }

  // SINKRONISASI COURSE PROGRESS
  // Mengonversi progres mata kuliah ke format Map agar bisa disimpan
  // secara transparan di Firestore. Memungkinkan akses progres belajar antar-perangkat.
  Map<String, dynamic> toMap() {
    return {
      'isPreTestPassed': isPreTestPassed,
      'completedSubChapterIds': completedSubChapterIds,
      'quizScores': quizScores,
      'isCoursePassed': isCoursePassed,
      'isFinalExamPassed': isFinalExamPassed,
      'finalExamScore': finalExamScore,
      'quizHistory': quizHistory.map((k, v) => MapEntry(k, v.map((e) => e.toMap()).toList())),
      'finalExamHistory': finalExamHistory.map((e) => e.toMap()).toList(),
      'preTestScore': preTestScore,
      'preTestHistory': preTestHistory.map((e) => e.toMap()).toList(),
      'isReviewSessionDone': isReviewSessionDone,
      'isFinalized': isFinalized,
    };
  }

  factory CourseProgress.fromMap(Map<String, dynamic> map) {
    try {
      return CourseProgress(
        isPreTestPassed: map['isPreTestPassed'] ?? false,
        completedSubChapterIds: map['completedSubChapterIds'] != null 
            ? List<String>.from(map['completedSubChapterIds']) 
            : [],
        quizScores: map['quizScores'] != null 
            ? Map<String, double>.from(map['quizScores'].map((k, v) => MapEntry(k, (v as num).toDouble()))) 
            : {},
        isCoursePassed: map['isCoursePassed'] ?? false,
        isFinalExamPassed: map['isFinalExamPassed'] ?? false,
        finalExamScore: (map['finalExamScore'] as num?)?.toDouble(),
        quizHistory: map['quizHistory'] != null 
            ? (map['quizHistory'] as Map).map((k, v) => MapEntry(
                k as String,
                (v as List).map((e) => QuizAttempt.fromMap(Map<String, dynamic>.from(e))).toList(),
              )) 
            : {},
        finalExamHistory: map['finalExamHistory'] != null
            ? (map['finalExamHistory'] as List)
                .map((e) => QuizAttempt.fromMap(Map<String, dynamic>.from(e)))
                .toList()
            : [],
        preTestScore: (map['preTestScore'] as num?)?.toDouble(),
        preTestHistory: map['preTestHistory'] != null
            ? (map['preTestHistory'] as List)
                .map((e) => QuizAttempt.fromMap(Map<String, dynamic>.from(e)))
                .toList()
            : [],
        isReviewSessionDone: map['isReviewSessionDone'] ?? false,
        isFinalized: map['isFinalized'] ?? false,
      );
    } catch (e) {
      debugPrint('CourseProgress: Error parsing fromMap: $e. Returning empty progress.');
      return CourseProgress.empty();
    }
  }
}
