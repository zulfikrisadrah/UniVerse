import 'package:hive/hive.dart';

part 'game_constants.g.dart';

@HiveType(typeId: 1)
enum SideJobLevel {
  @HiveField(0)
  none,
  @HiveField(1)
  ojol,
  @HiveField(2)
  jualanOnline,
  @HiveField(3)
  investasi,
}

@HiveType(typeId: 2)
enum Semester {
  @HiveField(7)
  s0,
  @HiveField(0)
  s1,
  @HiveField(1)
  s2,
  @HiveField(2)
  s3,
  @HiveField(3)
  s4,
  @HiveField(4)
  s5,
  @HiveField(5)
  s6,
  @HiveField(6)
  s7,
}

class SideJobData {
  final SideJobLevel level;
  final String name;
  final String description;
  final double incomePerMinute;
  final int energyCostPerMinute;
  final double upgradeCost;
  final int maxWorkMinutesPerDay;
  final double failureChance;

  const SideJobData({
    required this.level,
    required this.name,
    required this.description,
    required this.incomePerMinute,
    required this.energyCostPerMinute,
    required this.upgradeCost,
    this.maxWorkMinutesPerDay = 240,
    this.failureChance = 0.0,
  });
}

const Map<SideJobLevel, SideJobData> sideJobDataMap = {
  SideJobLevel.none: SideJobData(
    level: SideJobLevel.none,
    name: 'Belum Bekerja',
    description: 'Anda belum memiliki pekerjaan sampingan.',
    incomePerMinute: 0,
    energyCostPerMinute: 0,
    upgradeCost: 0,
  ),
  SideJobLevel.ojol: SideJobData(
    level: SideJobLevel.ojol,
    name: 'Ojek Online',
    description: 'Bekerja sebagai driver ojek online.',
    incomePerMinute: 4000,
    energyCostPerMinute: 2,
    upgradeCost: 0,
    maxWorkMinutesPerDay: 240,
  ),
  SideJobLevel.jualanOnline: SideJobData(
    level: SideJobLevel.jualanOnline,
    name: 'Jualan Online',
    description: 'Berjualan produk secara online.',
    incomePerMinute: 10000,
    energyCostPerMinute: 3,
    upgradeCost: 2000000,
    maxWorkMinutesPerDay: 120,
  ),
  SideJobLevel.investasi: SideJobData(
    level: SideJobLevel.investasi,
    name: 'Investasi',
    description: 'Berinvestasi di saham dan crypto.',
    incomePerMinute: 25000,
    energyCostPerMinute: 5,
    upgradeCost: 10000000,
    maxWorkMinutesPerDay: 60,
    failureChance: 0.1,
  ),
};

class FoodData {
  final String id;
  final String name;
  final String description;
  final double price;
  final double energyRestore;
  final double? rewardBonus;
  final int? durationMinutes;

  const FoodData({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.energyRestore,
    this.rewardBonus,
    this.durationMinutes,
  });
}

const List<FoodData> canteenFoods = [
  FoodData(
    id: 'nasi_murah',
    name: 'Nasi Putih',
    description: 'Nasi putih sederhana.',
    price: 15000,
    energyRestore: 15,
  ),
  FoodData(
    id: 'nasi_lauk',
    name: 'Nasi + Lauk',
    description: 'Nasi dengan lauk ayam/ikan.',
    price: 30000,
    energyRestore: 35,
  ),
  FoodData(
    id: 'nasi_komplit',
    name: 'Nasi Komplit',
    description: 'Nasi dengan lauk lengkap dan sayur.',
    price: 50000,
    energyRestore: 60,
  ),
  FoodData(
    id: 'kopi',
    name: 'Kopi',
    description: 'Kopi untuk meningkatkan fokus.',
    price: 12000,
    energyRestore: 12,
  ),
  FoodData(
    id: 'snack',
    name: 'Snack & Minuman',
    description: 'Cemilan ringan.',
    price: 10000,
    energyRestore: 10,
  ),
  FoodData(
    id: 'nasi_spesial',
    name: 'Nasi Spesial',
    description: 'Nasi komplit dengan vitamin ekstra.',
    price: 70000,
    energyRestore: 80,
    rewardBonus: 0.2,
    durationMinutes: 15,
  ),
];

class GameBalance {
  static const double energyMinimum = 0.0;
  static const double energyMaximum = 100.0;

  static const double startingMoney = 500000;

  static const double sppCost = 1000000;

  // Energy cost
  static const double energyCostPerSubChapter = 20.0;
  static const double energyCostPerQuiz = 20.0;
  static const double energyCostPerPreTest = 20.0;
  static const double energyCostPerFinalExam = 20.0;

  // Offline regeneration: 1% per 3 menit (180 detik)
  static const int offlineRegenIntervalSeconds = 180;
  static const double offlineRegenAmount = 1.0;
  static const double maxOfflineRegenHours = 8.0;

  // Trophies per activity
  static const int trophiesPerStudySession = 5;
  static const int trophiesPerPreTest = 20;
  static const int trophiesPerExamPass = 20;
  static const int trophiesPerUpgrade = 50;
  static const int trophiesPerSemesterComplete = 100;

  // Arcade rewards
  static const double arcadeRewardPerAnswer = 5000.0;
  static const double arcadeEnergyCost = 10.0;
  static int getTrophiesForArcade(int correctAnswers) {
    return correctAnswers * 3;
  }
}
