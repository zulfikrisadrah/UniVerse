import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/player_model.dart';
import '../models/game_constants.dart';
import '../models/academic_models.dart';
import 'firestore_service.dart';

class DatabaseService {
  static const String _identityBoxName = 'players_identity';
  static const String _statsBoxName = 'players_stats';
  static const String _careerBoxName = 'players_career';
  static const String _academicBoxName = 'players_academic_state';
  static const String _settingsBoxName = 'settings_v2';
  
  static DatabaseService? _instance;
  static DatabaseService get instance => _instance ??= DatabaseService._();
  
  DatabaseService._();
  
  Box<PlayerIdentity>? _identityBox;
  Box<PlayerStats>? _statsBox;
  Box<PlayerCareer>? _careerBox;
  Box<PlayerAcademicRecord>? _academicBox;
  Box? _settingsBox;
  final FirestoreService _firestore = FirestoreService();
  
  // ============================================================================
  // FITUR: INITIALIZATION (Inisialisasi Database Lokal)
  // Membuka semua Hive box dan mendaftarkan adapter untuk tipe data custom.
  // Methods:
  //   - initialize() : Buka semua Hive box (identity, stats, career, academic, trivia, curriculum)
  // ============================================================================
  
  Future<void> initialize() async {
    await Hive.initFlutter();

    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(SideJobLevelAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(SemesterAdapter());
    }
    if (!Hive.isAdapterRegistered(10)) {
      Hive.registerAdapter(PlayerModelAdapter());
    }
    if (!Hive.isAdapterRegistered(11)) {
      Hive.registerAdapter(PlayerStatsAdapter());
    }
    if (!Hive.isAdapterRegistered(12)) {
      Hive.registerAdapter(PlayerIdentityAdapter());
    }
    if (!Hive.isAdapterRegistered(13)) {
      Hive.registerAdapter(PlayerCareerAdapter());
    }
    if (!Hive.isAdapterRegistered(14)) {
      Hive.registerAdapter(PlayerAcademicRecordAdapter());
    }
    if (!Hive.isAdapterRegistered(20)) {
      Hive.registerAdapter(CourseAdapter());
    }
    if (!Hive.isAdapterRegistered(21)) {
      Hive.registerAdapter(SubChapterAdapter());
    }
    if (!Hive.isAdapterRegistered(22)) {
      Hive.registerAdapter(AcademicQuestionAdapter());
    }
    if (!Hive.isAdapterRegistered(23)) {
      Hive.registerAdapter(CourseProgressAdapter());
    }
    if (!Hive.isAdapterRegistered(24)) {
      Hive.registerAdapter(QuizAttemptAdapter());
    }
    
    _identityBox = await Hive.openBox<PlayerIdentity>(_identityBoxName);
    _statsBox = await Hive.openBox<PlayerStats>(_statsBoxName);
    _careerBox = await Hive.openBox<PlayerCareer>(_careerBoxName);
    _academicBox = await Hive.openBox<PlayerAcademicRecord>(_academicBoxName);
    
    _settingsBox = await Hive.openBox(_settingsBoxName);
    
    await Hive.openBox('trivia_cache');
    
    await Hive.openBox('curriculum_cache');
  }
  
  // ============================================================================
  // FITUR: PLAYER DATA (CRUD + Cloud Sync)
  // Mengelola data pemain: baca dari Hive, tulis ke Hive + Firestore, sinkronisasi.
  // Strategi: Local-First (Hive AWAIT) + Async Cloud Sync (Firestore fire-and-forget).
  // Methods:
  //   - getPlayer()                 : Reassemble PlayerModel dari 4 Hive box
  //   - _savePlayerToNormalizedBoxes(): Pecah PlayerModel ke 4 Hive box (sharding)
  //   - createPlayer()              : Buat profil baru (Hive + Firestore)
  //   - savePlayer()                : Full save (Hive AWAIT + Firestore fire-and-forget)
  //   - syncWithCloud()             : membandingkan data lokal vs cloud (Last-Write-Wins)
  // ============================================================================
  
  PlayerModel? getPlayer(String uid) {
    if (uid.isEmpty) return null;
    
    final identity = _identityBox?.get(uid);
    if (identity == null) {
      debugPrint('DatabaseService: No identity found for $uid');
      return null;
    }

    final stats = _statsBox?.get(uid);
    final career = _careerBox?.get(uid);
    final academic = _academicBox?.get(uid);

    debugPrint('DatabaseService: Reassembling PlayerModel for $uid (LastUpdated: ${stats?.lastUpdated})');

    return PlayerModel(
      uid: uid, 
      username: identity.username,
      email: identity.email,
      createdAt: identity.createdAt,
      // Stats
      energy: stats?.energy ?? 100.0,
      money: stats?.money,
      trophies: stats?.trophies ?? 0,
      rewardBonus: stats?.rewardBonus ?? 0.0,
      rewardExpiry: stats?.rewardExpiry,
      totalPlayTimeMinutes: stats?.totalPlayTimeMinutes ?? 0,
      lastOnlineTime: stats?.lastOnlineTime,
      answeredTriviaIds: stats?.answeredTriviaIds,
      enabledTriviaCategories: stats?.enabledTriviaCategories,
      dailyMissionsData: stats?.dailyMissionsData,
      lastMissionReset: stats?.lastMissionReset,
      lastUpdated: stats?.lastUpdated,
      // Career
      sideJobLevel: career?.sideJobLevel ?? SideJobLevel.none,
      isWorking: career?.isWorking ?? false,
      workMinutesToday: career?.workMinutesToday ?? 0,
      lastWorkDate: career?.lastWorkDate,
      // Academic
      currentSemester: academic?.currentSemester ?? Semester.s0,
      isSppPaid: academic?.isSppPaid ?? false,
      isKrsRegistered: academic?.isKrsRegistered ?? false,
      ipPerSemester: academic?.ipPerSemester,
      ipkKumulatif: academic?.ipkKumulatif ?? 0.0,
      totalSks: academic?.totalSks ?? 0,
      isSertifikatS7: academic?.isSertifikatS7 ?? false,
      isGraduated: academic?.isGraduated ?? false,
      academicProgress: academic?.academicProgress,
    );
  }
  
  Future<void> _savePlayerToNormalizedBoxes(PlayerModel player) async {
    final uid = player.uid;

    await _identityBox?.put(uid, PlayerIdentity(
      uid: uid,
      username: player.username,
      email: player.email,
      createdAt: player.createdAt,
    ));

    await _statsBox?.put(uid, PlayerStats(
      energy: player.energy,
      money: player.money,
      trophies: player.trophies,
      rewardBonus: player.rewardBonus,
      rewardExpiry: player.rewardExpiry,
      totalPlayTimeMinutes: player.totalPlayTimeMinutes,
      lastOnlineTime: player.lastOnlineTime,
      answeredTriviaIds: player.answeredTriviaIds,
      enabledTriviaCategories: player.enabledTriviaCategories,
      dailyMissionsData: player.dailyMissionsData,
      lastMissionReset: player.lastMissionReset,
      lastUpdated: player.lastUpdated,
    ));

    await _careerBox?.put(uid, PlayerCareer(
      sideJobLevel: player.sideJobLevel,
      isWorking: player.isWorking,
      workMinutesToday: player.workMinutesToday,
      lastWorkDate: player.lastWorkDate,
    ));

    await _academicBox?.put(uid, PlayerAcademicRecord(
      currentSemester: player.currentSemester,
      isSppPaid: player.isSppPaid,
      isKrsRegistered: player.isKrsRegistered,
      ipPerSemester: player.ipPerSemester,
      ipkKumulatif: player.ipkKumulatif,
      totalSks: player.totalSks,
      isSertifikatS7: player.isSertifikatS7,
      isGraduated: player.isGraduated,
      academicProgress: player.academicProgress,
    ));
  }
  
  Future<PlayerModel> createPlayer({
    required String uid,
    required String email,
    required String username,
  }) async {
    final player = PlayerModel.fromFirebaseAuth(
      uid: uid,
      email: email,
      username: username,
    );
    
    await _savePlayerToNormalizedBoxes(player);
    await _firestore.savePlayer(player);
    return player;
  }
  
  Future<void> savePlayer(PlayerModel player, {bool wait = false}) async {
    await _savePlayerToNormalizedBoxes(player);
    if (wait) {
      await _firestore.savePlayer(player);
    } else {
      _firestore.savePlayer(player).catchError((e) {
        debugPrint('Cloud sync failed: $e');
      });
    }
  }

  Future<PlayerModel?> syncWithCloud(String uid, {bool forceCloud = false}) async {
    final localPlayer = getPlayer(uid);
    
    try {
      final playerDoc = await _firestore.getDocument(uid).timeout(
        const Duration(seconds: 5), 
        onTimeout: () => throw TimeoutException('Metadata sync timed out'),
      );

      if (playerDoc == null || !playerDoc.exists || playerDoc.data() == null) {
        debugPrint('DatabaseService: No cloud doc found. Using local.');
        return localPlayer;
      }

      final data = playerDoc.data() as Map<String, dynamic>;
      DateTime? cloudTime;
      if (data.containsKey('lastUpdated')) {
        cloudTime = DateTime.parse(data['lastUpdated']);
      }

      if (localPlayer != null && cloudTime != null) {
        if (cloudTime.isAtSameMomentAs(localPlayer.lastUpdated)) {
          debugPrint('DatabaseService: UP-TO-DATE. Local matches Cloud (${cloudTime.toIso8601String()}).');
          return localPlayer;
        }
      }

      final cloudPlayer = await _firestore.getPlayer(uid, cachedDoc: playerDoc).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          debugPrint('DatabaseService: Full cloud sync timed out. Falling back to local.');
          throw TimeoutException('Full sync timed out');
        },
      );
      
      if (cloudPlayer == null) return localPlayer;
      
      if (localPlayer == null || forceCloud) {
        debugPrint('DatabaseService: ${forceCloud ? "Forcing" : "Initial"} Cloud Data for $uid');
        await _savePlayerToNormalizedBoxes(cloudPlayer);
        return cloudPlayer;
      }
      
      final bool localHasMissions = localPlayer.dailyMissionsData.isNotEmpty;
      final bool cloudHasMissions = cloudPlayer.dailyMissionsData.isNotEmpty;

      // CONFLICT RESOLUTION: Last-Write-Wins (LWW) with Smart Override (Missions Safeguard)
      if (cloudPlayer.lastUpdated.isAfter(localPlayer.lastUpdated) || (cloudHasMissions && !localHasMissions)) {
        debugPrint('DatabaseService: Cloud data is newer or has missions. Updating local.');
        await _savePlayerToNormalizedBoxes(cloudPlayer);
        return cloudPlayer;
      } else if (localPlayer.lastUpdated.isAfter(cloudPlayer.lastUpdated)) {
        debugPrint('DatabaseService: Local data is newer. Syncing to cloud.');
        await _firestore.savePlayer(localPlayer).catchError((e) => debugPrint('Sync error: $e'));
        return localPlayer;
      }
      
      return localPlayer;
    } catch (e) {
      debugPrint('DatabaseService: Sync error for $uid: $e. Returning localPlayer.');
      return localPlayer;
    }
  }

  // ============================================================================
  // FITUR: GRANULAR SAVES (Penyimpanan Per-Segmen)
  // Simpan hanya segmen data tertentu untuk mengurangi overhead I/O.
  // Setiap method: Hive (AWAIT) + Firestore (fire-and-forget).
  // Methods:
  //   - saveIdentity() : Simpan identity saja (username, email)
  //   - saveStats()    : Simpan stats saja (energy, money, trophies, missions)
  //   - saveCareer()   : Simpan career saja (job level, isWorking, minutes)
  //   - saveAcademic() : Simpan academic saja (semester, progress, IPK)
  //   - deletePlayer() : Hapus semua data pemain dari Hive
  // ============================================================================

  Future<void> saveIdentity(PlayerModel player) async {
    await _identityBox?.put(player.uid, PlayerIdentity(
      uid: player.uid,
      username: player.username,
      email: player.email,
      createdAt: player.createdAt,
    ));
  }

  Future<void> saveStats(PlayerModel player, {bool wait = false}) async {
    await _statsBox?.put(player.uid, PlayerStats(
      energy: player.energy,
      money: player.money,
      trophies: player.trophies,
      rewardBonus: player.rewardBonus,
      rewardExpiry: player.rewardExpiry,
      totalPlayTimeMinutes: player.totalPlayTimeMinutes,
      lastOnlineTime: player.lastOnlineTime,
      answeredTriviaIds: player.answeredTriviaIds,
      enabledTriviaCategories: player.enabledTriviaCategories,
      dailyMissionsData: player.dailyMissionsData,
      lastMissionReset: player.lastMissionReset,
      lastUpdated: player.lastUpdated,
    ));
    
    if (wait) {
      await _firestore.savePlayer(player);
    } else {
      _firestore.savePlayer(player).catchError((e) => debugPrint('Cloud sync failed: $e'));
    }
  }

  Future<void> saveCareer(PlayerModel player, {bool wait = false}) async {
    await _careerBox?.put(player.uid, PlayerCareer(
      sideJobLevel: player.sideJobLevel,
      isWorking: player.isWorking,
      workMinutesToday: player.workMinutesToday,
      lastWorkDate: player.lastWorkDate,
    ));

    if (wait) {
      await _firestore.savePlayer(player);
    } else {
      _firestore.savePlayer(player).catchError((e) => debugPrint('Cloud sync failed: $e'));
    }
  }

  Future<void> saveAcademic(PlayerModel player, {bool wait = false}) async {
    await _academicBox?.put(player.uid, PlayerAcademicRecord(
      currentSemester: player.currentSemester,
      isSppPaid: player.isSppPaid,
      isKrsRegistered: player.isKrsRegistered,
      ipPerSemester: player.ipPerSemester,
      ipkKumulatif: player.ipkKumulatif,
      totalSks: player.totalSks,
      isSertifikatS7: player.isSertifikatS7,
      isGraduated: player.isGraduated,
      academicProgress: player.academicProgress,
    ));

    if (wait) {
      await _firestore.savePlayer(player);
    } else {
      _firestore.savePlayer(player).catchError((e) => debugPrint('Cloud sync failed: $e'));
    }
  }

  // Delete player data from all local boxes
  Future<void> deletePlayer(String uid) async {
    await _identityBox?.delete(uid);
    await _statsBox?.delete(uid);
    await _careerBox?.delete(uid);
    await _academicBox?.delete(uid);
  }
  
  // ============================================================================
  // FITUR: SETTINGS (Pengaturan Aplikasi)
  // Menyimpan preferensi aplikasi seperti auto-login UID.
  // Methods:
  //   - getLastLoggedInUid()   : Ambil UID terakhir login (untuk auto-login)
  //   - setLastLoggedInUid()   : Simpan UID terakhir login
  //   - clearLastLoggedInUid() : Hapus UID saat logout
  // ============================================================================
  
  String? getLastLoggedInUid() {
    return _settingsBox?.get('lastUid');
  }
  
  Future<void> setLastLoggedInUid(String uid) async {
    await _settingsBox?.put('lastUid', uid);
  }
  
  Future<void> clearLastLoggedInUid() async {
    await _settingsBox?.delete('lastUid');
  }
  
  // ============================================================================
  // FITUR: LEADERBOARD (Peringkat Lokal)
  // Mengambil data leaderboard dari Hive lokal.
  // Methods:
  //   - getLeaderboard() : Reassemble semua pemain dari Hive, sort by trophies
  // ============================================================================
  
  List<PlayerModel> getLeaderboard() {
    if (_identityBox == null) return [];
    
    final players = <PlayerModel>[];
    for (var uid in _identityBox!.keys) {
      final p = getPlayer(uid.toString());
      if (p != null) players.add(p);
    }
    
    players.sort((a, b) => b.trophies.compareTo(a.trophies));
    return players;
  }
  
  // ============================================================================
  // FITUR: CLEANUP (Pembersihan Resource)
  // Menutup semua Hive box saat aplikasi ditutup.
  // Methods:
  //   - close() : Tutup semua Hive box
  // ============================================================================
  
  Future<void> close() async {
    await _identityBox?.close();
    await _statsBox?.close();
    await _careerBox?.close();
    await _academicBox?.close();
    await _settingsBox?.close();
  }
}
