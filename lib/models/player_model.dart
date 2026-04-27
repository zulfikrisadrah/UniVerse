import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'game_constants.dart';
import 'academic_models.dart';

part 'player_model.g.dart';

@HiveType(typeId: 10)
class PlayerModel extends HiveObject {
  @HiveField(0)
  String uid;
  
  @HiveField(1)
  String username;
  
  @HiveField(3)
  String email;
  
  @HiveField(4)
  DateTime createdAt;
  
  @HiveField(10, defaultValue: 100.0)
  double energy;
  
  @HiveField(11)
  double money;
  
  @HiveField(12, defaultValue: 0)
  int trophies;
  
  @HiveField(30)
  SideJobLevel sideJobLevel;
  
  @HiveField(31, defaultValue: false)
  bool isWorking;
  
  @HiveField(32, defaultValue: 0)
  int workMinutesToday;
  
  @HiveField(33)
  DateTime? lastWorkDate;
  
  @HiveField(40)
  Semester currentSemester;
  
  @HiveField(41, defaultValue: false)
  bool isSppPaid;
  
  @HiveField(42, defaultValue: false)
  bool isKrsRegistered;
  
  @HiveField(43)
  List<double> ipPerSemester;
  
  @HiveField(44, defaultValue: 0.0)
  double ipkKumulatif;
  
  @HiveField(45, defaultValue: 0)
  int totalSks;
  
  @HiveField(46, defaultValue: false)
  bool isSertifikatS7;
  
  @HiveField(47, defaultValue: false)
  bool isGraduated;
  
  @HiveField(61, defaultValue: 0.0)
  double rewardBonus;
  
  @HiveField(62)
  DateTime? rewardExpiry;
  
  @HiveField(71, defaultValue: 0)
  int totalPlayTimeMinutes;

  @HiveField(72)
  DateTime lastOnlineTime;

  @HiveField(80)
  List<Map<dynamic, dynamic>> dailyMissionsData;

  @HiveField(81)
  DateTime? lastMissionReset;

  @HiveField(82)
  Map<String, List<String>> answeredTriviaIds;

  @HiveField(83)
  List<String> enabledTriviaCategories;

  @HiveField(84)
  Map<String, CourseProgress> academicProgress;

  @HiveField(90)
  DateTime lastUpdated;

  PlayerModel({
    required this.uid,
    required this.username,
    required this.email,
    DateTime? createdAt,
    this.energy  = 100.0,
    double? money,
    this.trophies = 0,
    this.sideJobLevel = SideJobLevel.none,
    this.isWorking = false,
    this.workMinutesToday = 0,
    this.lastWorkDate,
    this.currentSemester = Semester.s0,
    this.isSppPaid = false,
    this.isKrsRegistered = false,
    List<double>? ipPerSemester,
    this.ipkKumulatif = 0.0,
    this.totalSks = 0,
    this.isSertifikatS7 = false,
    this.isGraduated = false,
    this.rewardBonus = 0.0,
    this.rewardExpiry,
    this.totalPlayTimeMinutes = 0,
    DateTime? lastOnlineTime,
    List<Map<dynamic, dynamic>>? dailyMissionsData,
    this.lastMissionReset,
    Map<String, List<String>>? answeredTriviaIds,
    List<String>? enabledTriviaCategories,
    Map<String, CourseProgress>? academicProgress,
    DateTime? lastUpdated,
  }) :
    createdAt = createdAt ?? DateTime.now(),
    money = money ?? GameBalance.startingMoney,
    ipPerSemester = ipPerSemester ?? [],
    dailyMissionsData = dailyMissionsData ?? [],
    answeredTriviaIds = answeredTriviaIds ?? {},
    enabledTriviaCategories = enabledTriviaCategories ?? ['android', 'javascript', 'python', 'java', 'html', 'css'],
    academicProgress = academicProgress ?? {},
    lastOnlineTime = lastOnlineTime ?? DateTime.now(),
    lastUpdated = lastUpdated ?? DateTime.now();

  // Buat player baru setelah register
  factory PlayerModel.fromFirebaseAuth({
    required String uid,
    required String email,
    required String username,
  }) {
    return PlayerModel(
      uid: uid,
      email: email,
      username: username,
    );
  }

  double calculateSemesterIP(List<Course> courses) {
    if (courses.isEmpty) return 0.0;
    
    double totalPoints = 0;
    int totalSksInSemester = 0;
    
    for (var course in courses) {
      totalSksInSemester += course.sks;
      final progress = academicProgress[course.id];
      if (progress != null && progress.isFinalized) {
        final score = progress.calculateFinalGrade(course);
        final gradePoint = progress.getGradePoint(score);
        totalPoints += gradePoint * course.sks;
      }
    }
    
    return totalSksInSemester == 0 ? 0.0 : totalPoints / totalSksInSemester;
  }

  void updateCumulativeGPA() {
    if (ipPerSemester.isEmpty) {
      ipkKumulatif = 0.0;
      return;
    }
    
    double totalIp = 0;
    int countedSemesters = 0;
    
    for (var ip in ipPerSemester) {
      if (ip > 0) { 
        totalIp += ip;
        countedSemesters++;
      }
    }
    
    ipkKumulatif = countedSemesters == 0 ? 0.0 : totalIp / countedSemesters;
  }

  bool isSemesterCompleted(List<Course> semesterCourses) {
    if (semesterCourses.isEmpty) return false;
    
    for (var course in semesterCourses) {
      final progress = academicProgress[course.id];
      if (progress == null || !progress.isCoursePassed) return false;
    }
    return true;
  }

  SideJobData get currentSideJobData => sideJobDataMap[sideJobLevel]!;
  
  int get semesterNumber => currentSemester.index;
  
  bool canWorkToday() {
    if (sideJobLevel == SideJobLevel.none) return false;
    
    return workMinutesToday < currentSideJobData.maxWorkMinutesPerDay;
  }
  
  int get remainingWorkMinutes {
    if (sideJobLevel == SideJobLevel.none) return 0;
    return currentSideJobData.maxWorkMinutesPerDay - workMinutesToday;
  }
  
  bool get isRewardBonusActive {
    if (rewardBonus <= 0) return false;
    if (rewardExpiry == null) return false;
    return DateTime.now().isBefore(rewardExpiry!);
  }

  int get rewardRemainingSeconds {
    if (!isRewardBonusActive) return 0;
    return rewardExpiry!.difference(DateTime.now()).inSeconds;
  }

  static String formatCurrency(double amount) {
    if (amount >= 1000000) {
      return 'Rp ${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return 'Rp ${(amount / 1000).toStringAsFixed(0)}K';
    }
    return 'Rp ${amount.toStringAsFixed(0)}';
  }

  String get formattedMoney => formatCurrency(money);

  /// HUBUNGAN HIVE-FIRESTORE
  /// Method toMap() digunakan untuk mengonversi objek PlayerModel (Dart) menjadi Map (JSON),
  /// yang kemudian dikirim dari penyimpanan lokal (Hive) ke Cloud Firestore.
  Map<String, dynamic> toMap({bool includeAcademic = true}) {
    final map = {
      'uid': uid,
      'username': username,
      'email': email,
      'createdAt': createdAt.toIso8601String(),
      'energy': energy,
      'money': money,
      'trophies': trophies,
      'sideJobLevel': sideJobLevel.index,
      'isWorking': isWorking,
      'workMinutesToday': workMinutesToday,
      'lastWorkDate': lastWorkDate?.toIso8601String(),
      'currentSemester': currentSemester.index,
      'isSppPaid': isSppPaid,
      'isKrsRegistered': isKrsRegistered,
      'ipPerSemester': ipPerSemester,
      'ipkKumulatif': ipkKumulatif,
      'totalSks': totalSks,
      'isSertifikatS7': isSertifikatS7,
      'isGraduated': isGraduated,
      'rewardBonus': rewardBonus,
      'rewardExpiry': rewardExpiry?.toIso8601String(),
      'totalPlayTimeMinutes': totalPlayTimeMinutes,
      'lastOnlineTime': lastOnlineTime.toIso8601String(),
      'dailyMissionsData': dailyMissionsData,
      'lastMissionReset': lastMissionReset?.toIso8601String(),
      'answeredTriviaIds': answeredTriviaIds,
      'enabledTriviaCategories': enabledTriviaCategories,
      'lastUpdated': lastUpdated.toIso8601String(),
    };

    if (includeAcademic) {
      map['academicProgress'] = academicProgress.map((k, v) => MapEntry(k, v.toMap()));
    }

    return map;
  }

  factory PlayerModel.fromMap(Map<String, dynamic> map, {Map<String, dynamic>? academicData}) {
    DateTime parseDate(dynamic value) {
      if (value is String) return DateTime.parse(value);
      return DateTime.now();
    }

    DateTime? parseNullableDate(dynamic value) {
      if (value == null) return null;
      if (value is String) return DateTime.parse(value);
      return null;
    }

    try {
      final combinedAcademic = academicData ?? map['academicProgress'] as Map? ?? {};

      return PlayerModel(
        uid: map['uid'] ?? '',
        username: map['username'] ?? '',
        email: map['email'] ?? '',
        createdAt: parseDate(map['createdAt']),
        energy: (map['energy'] as num?)?.toDouble() ?? 100.0,
        money: (map['money'] as num?)?.toDouble() ?? GameBalance.startingMoney,
        trophies: map['trophies'] ?? 0,
        sideJobLevel: SideJobLevel.values[(map['sideJobLevel'] as num?)?.toInt() ?? 0],
        isWorking: map['isWorking'] ?? false,
        workMinutesToday: (map['workMinutesToday'] as num?)?.toInt() ?? 0,
        lastWorkDate: parseNullableDate(map['lastWorkDate']),
        currentSemester: Semester.values[(map['currentSemester'] as num?)?.toInt() ?? 0],
        isSppPaid: map['isSppPaid'] ?? false,
        isKrsRegistered: map['isKrsRegistered'] ?? false,
        ipPerSemester: (map['ipPerSemester'] as List?)?.map((e) => (e as num).toDouble()).toList() ?? [],
        ipkKumulatif: (map['ipkKumulatif'] as num?)?.toDouble() ?? 0.0,
        totalSks: (map['totalSks'] as num?)?.toInt() ?? 0,
        isSertifikatS7: map['isSertifikatS7'] ?? false,
        isGraduated: map['isGraduated'] ?? false,
        rewardBonus: (map['rewardBonus'] as num?)?.toDouble() ?? 0.0,
        rewardExpiry: parseNullableDate(map['rewardExpiry']),
        totalPlayTimeMinutes: (map['totalPlayTimeMinutes'] as num?)?.toInt() ?? 0,
        lastOnlineTime: parseDate(map['lastOnlineTime']),
        dailyMissionsData: (map['dailyMissionsData'] as List?)
            ?.map((e) => (e as Map).cast<dynamic, dynamic>())
            .toList() ?? [],
        lastMissionReset: parseNullableDate(map['lastMissionReset']),
        answeredTriviaIds: (map['answeredTriviaIds'] as Map?)?.map((k, v) =>
            MapEntry(k as String, (v as List).cast<String>())) ?? {},
        enabledTriviaCategories: (map['enabledTriviaCategories'] as List?)?.cast<String>() ?? ['android', 'javascript', 'python', 'java', 'html', 'css'],
        academicProgress: combinedAcademic.map((k, v) {
          final data = v as Map;
          return MapEntry(k as String, CourseProgress.fromMap(data.cast<String, dynamic>()));
        }),
        lastUpdated: parseDate(map['lastUpdated']),
      );
    } catch (e) {
      debugPrint('PlayerModel: FATAL PARSING ERROR: $e. Using emergency fallback.');
      return PlayerModel(
        uid: map['uid'] ?? 'ERROR',
        username: map['username'] ?? 'Player',
        email: map['email'] ?? '',
        createdAt: DateTime.now(),
        lastOnlineTime: DateTime.now(),
        lastUpdated: DateTime.now(),
      );
    }
  }
  
  @override
  String toString() {
    return 'Player($username, Sem $semesterNumber, energy: $energy%, Money: $formattedMoney)';
  }
}

// ============================================================================
// SUB-MODELS FOR NORMALIZATION
// ============================================================================

@HiveType(typeId: 11)
class PlayerStats extends HiveObject {
  @HiveField(0, defaultValue: 100.0)
  double energy;
  
  @HiveField(1)
  double money;
  
  @HiveField(2, defaultValue: 0)
  int trophies;
  
  @HiveField(5, defaultValue: 0.0)
  double rewardBonus;
  
  @HiveField(6)
  DateTime? rewardExpiry;
  
  @HiveField(8, defaultValue: 0)
  int totalPlayTimeMinutes;

  @HiveField(9)
  DateTime lastOnlineTime;

  @HiveField(10)
  Map<String, List<String>> answeredTriviaIds;

  @HiveField(11)
  List<String> enabledTriviaCategories;

  @HiveField(12)
  List<Map<dynamic, dynamic>> dailyMissionsData;

  @HiveField(13)
  DateTime? lastMissionReset;

  @HiveField(14)
  DateTime lastUpdated;

  PlayerStats({
    this.energy = 100.0,
    required this.money,
    this.trophies = 0,
    this.rewardBonus = 0.0,
    this.rewardExpiry,
    this.totalPlayTimeMinutes = 0,
    DateTime? lastOnlineTime,
    Map<String, List<String>>? answeredTriviaIds,
    List<String>? enabledTriviaCategories,
    List<Map<dynamic, dynamic>>? dailyMissionsData,
    this.lastMissionReset,
    DateTime? lastUpdated,
  }) : 
    lastOnlineTime = lastOnlineTime ?? DateTime.now(),
    answeredTriviaIds = answeredTriviaIds ?? {},
    enabledTriviaCategories = enabledTriviaCategories ?? ['android', 'javascript', 'python', 'java', 'html', 'css'],
    dailyMissionsData = dailyMissionsData ?? [],
    lastUpdated = lastUpdated ?? DateTime.now();

  /// SINKRONISASI STATS
  /// Mengonversi statistik pemain ke format Map untuk sinkronisasi cloud granular.
  Map<String, dynamic> toMap() => {
    'energy': energy,
    'money': money,
    'trophies': trophies,
    'rewardBonus': rewardBonus,
    'rewardExpiry': rewardExpiry?.toIso8601String(),
    'totalPlayTimeMinutes': totalPlayTimeMinutes,
    'lastOnlineTime': lastOnlineTime.toIso8601String(),
    'answeredTriviaIds': answeredTriviaIds,
    'enabledTriviaCategories': enabledTriviaCategories,
    'dailyMissionsData': dailyMissionsData,
    'lastMissionReset': lastMissionReset?.toIso8601String(),
    'lastUpdated': lastUpdated.toIso8601String(),
  };
}

@HiveType(typeId: 12)
class PlayerIdentity extends HiveObject {
  @HiveField(0)
  String uid;
  
  @HiveField(1)
  String username;
  
  @HiveField(2)
  String email;
  
  @HiveField(3)
  DateTime createdAt;

  PlayerIdentity({
    required this.uid,
    required this.username,
    required this.email,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// SINKRONISASI IDENTITY
  /// Mengonversi data identitas pemain ke format Map untuk registrasi/update di Firestore.
  Map<String, dynamic> toMap() => {
    'uid': uid,
    'username': username,
    'email': email,
    'createdAt': createdAt.toIso8601String(),
  };
}

@HiveType(typeId: 13)
class PlayerCareer extends HiveObject {
  @HiveField(0)
  SideJobLevel sideJobLevel;
  
  @HiveField(1, defaultValue: false)
  bool isWorking;
  
  @HiveField(2, defaultValue: 0)
  int workMinutesToday;
  
  @HiveField(3)
  DateTime? lastWorkDate;

  PlayerCareer({
    this.sideJobLevel = SideJobLevel.none,
    this.isWorking = false,
    this.workMinutesToday = 0,
    this.lastWorkDate,
  });

  /// SINKRONISASI CAREER
  /// Mengonversi data karir/pekerjaan ke format Map untuk sinkronisasi status kerja ke cloud.
  Map<String, dynamic> toMap() => {
    'sideJobLevel': sideJobLevel.index,
    'isWorking': isWorking,
    'workMinutesToday': workMinutesToday,
    'lastWorkDate': lastWorkDate?.toIso8601String(),
  };
}

@HiveType(typeId: 14)
class PlayerAcademicRecord extends HiveObject {
  @HiveField(0)
  Semester currentSemester;
  
  @HiveField(1, defaultValue: false)
  bool isSppPaid;
  
  @HiveField(2, defaultValue: false)
  bool isKrsRegistered;
  
  @HiveField(3)
  List<double> ipPerSemester;
  
  @HiveField(4, defaultValue: 0.0)
  double ipkKumulatif;
  
  @HiveField(5, defaultValue: 0)
  int totalSks;
  
  @HiveField(6, defaultValue: false)
  bool isSertifikatS7;
  
  @HiveField(7, defaultValue: false)
  bool isGraduated;

  @HiveField(8)
  Map<String, CourseProgress> academicProgress;

  PlayerAcademicRecord({
    this.currentSemester = Semester.s0,
    this.isSppPaid = false,
    this.isKrsRegistered = false,
    List<double>? ipPerSemester,
    this.ipkKumulatif = 0.0,
    this.totalSks = 0,
    this.isSertifikatS7 = false,
    this.isGraduated = false,
    Map<String, CourseProgress>? academicProgress,
  }) : 
    ipPerSemester = ipPerSemester ?? [],
    academicProgress = academicProgress ?? {};

  /// SINKRONISASI ACADEMIC
  /// Mengonversi seluruh rekam jejak akademik (IPK, SKS, Progres) ke format Map
  /// agar bisa disimpan sebagai sub-koleksi atau field di Firestore.
  Map<String, dynamic> toMap() => {
    'currentSemester': currentSemester.index,
    'isSppPaid': isSppPaid,
    'isKrsRegistered': isKrsRegistered,
    'ipPerSemester': ipPerSemester,
    'ipkKumulatif': ipkKumulatif,
    'totalSks': totalSks,
    'isSertifikatS7': isSertifikatS7,
    'isGraduated': isGraduated,
    'academicProgress': academicProgress.map((k, v) => MapEntry(k, {
        'isPreTestPassed': v.isPreTestPassed,
        'completedSubChapterIds': v.completedSubChapterIds,
        'quizScores': v.quizScores,
        'isCoursePassed': v.isCoursePassed,
        'isFinalExamPassed': v.isFinalExamPassed,
        'finalExamScore': v.finalExamScore,
        'preTestScore': v.preTestScore,
        'quizHistory': v.quizHistory.map((sk, sv) => MapEntry(sk, sv.map((e) => e.toMap()).toList())),
        'finalExamHistory': v.finalExamHistory.map((e) => e.toMap()).toList(),
        'preTestHistory': v.preTestHistory.map((e) => e.toMap()).toList(),
        'isReviewSessionDone': v.isReviewSessionDone,
      })),
  };
}
