library university_life_simulator.game_manager;

import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/player_model.dart';
import '../models/game_constants.dart';
import 'database_service.dart';
import '../models/daily_mission.dart';
import 'dart:math';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/academic_models.dart';
import 'academic_service.dart';
import 'trivia_service.dart';
import 'firestore_service.dart';

class GameManager extends ChangeNotifier with WidgetsBindingObserver {
  static GameManager? _instance;
  static GameManager get instance => _instance ??= GameManager._();
  
  GameManager._();
  
  // STATE: PLAYER DATA
  PlayerModel? _currentPlayer;
  PlayerModel? get currentPlayer => _currentPlayer;
  
  // STATE: GAME TIMERS
  Timer? _workTimer;
  Timer? _buffTimer;
  Timer? _regenTimer;
  
  // STATE: GAME LOGIC & FLAGS
  bool _isInitialized = false;
  bool _isLoggingOut = false; // Mencegah background sync saat logout
  bool get isInitialized => _isInitialized;

  // STATE: DAILY MISSIONS
  List<DailyMission> _dailyMissions = [];
  List<DailyMission> get dailyMissions => _dailyMissions;

  // STATE: CONNECTIVITY & NETWORK
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;
  bool _isOffline = false;
  bool get isOffline => _isOffline;

  final _connectionController = StreamController<bool>.broadcast();
  Stream<bool> get connectionStream => _connectionController.stream;

  // STATE: ENERGY REGENERATION
  int _secondsUntilNextRegen = GameBalance.offlineRegenIntervalSeconds;
  int get secondsUntilNextRegen => _secondsUntilNextRegen;
  
  // ============================================================================
  // FITUR: INITIALIZATION & SESSION MANAGEMENT
  // Mengelola siklus hidup sesi pemain: login, logout, koneksi, dan pembuatan akun.
  // Methods:
  //   - initializeWithPlayer()    : Inisialisasi data pemain saat login (sync cloud/local)
  //   - _setupConnectivityListener(): Listener otomatis online/offline
  //   - createNewPlayer()          : Buat profil pemain baru setelah registrasi
  //   - cleanup()                  : Final sync & bersihkan state saat logout
  //   - changeUsername()           : Ganti username (biaya Rp 50K)
  //   - syncWithCloud()            : Sinkronisasi data lokal dan cloud
  // ============================================================================
  
  Future<void> initializeWithPlayer(String uid) async {
    try {
      ConnectivityResult connectivityResult = ConnectivityResult.none;
      try {
        connectivityResult = await Connectivity().checkConnectivity().timeout(
          const Duration(seconds: 3),
          onTimeout: () => ConnectivityResult.none,
        );
      } catch (e) {
        debugPrint('GameManager: Connectivity check failed: $e');
      }
      
      final bool hasNetwork = connectivityResult != ConnectivityResult.none;
      debugPrint('GameManager: Initial connectivity: $connectivityResult (hasNetwork=$hasNetwork)');
      
      // Attempt to sync with cloud if network is available.
      if (hasNetwork) {
        try {
          final stopwatch = Stopwatch()..start();
          _currentPlayer = await DatabaseService.instance.syncWithCloud(uid).timeout(const Duration(seconds: 8));
          stopwatch.stop();
          debugPrint('GameManager: Online Mode - Sync completed in ${stopwatch.elapsedMilliseconds}ms');
          
          _isOffline = false;
          AcademicService().syncWithFirestore();
        } catch (e) {
          debugPrint('GameManager: Cloud sync failed ($e). Falling back to local Hive.');
          _currentPlayer = DatabaseService.instance.getPlayer(uid);
          _isOffline = true;
        }
      } else {
        debugPrint('GameManager: No network. Starting in offline mode.');
        _currentPlayer = DatabaseService.instance.getPlayer(uid);
        _isOffline = true;
      }
      
      if (_currentPlayer != null) {
        if (_currentPlayer!.uid != uid) {
          debugPrint('GameManager: UID MISMATCH! Expected $uid, got ${_currentPlayer!.uid}. Forcing cloud recovery.');
          _currentPlayer = await DatabaseService.instance.syncWithCloud(uid, forceCloud: true);
        }
      }
      
      if (_currentPlayer == null) {
        if (!_isOffline) {
          debugPrint('GameManager: Local profile missing for UID $uid. Attempting recovery...');
          final user = FirebaseAuth.instance.currentUser;
          if (user != null) {
            _currentPlayer = await DatabaseService.instance.createPlayer(
              uid: uid,
              email: user.email ?? '',
              username: user.displayName ?? 'Player_${uid.substring(0, 4)}',
            );
            debugPrint('GameManager: Recovered profile for ${user.email}');
          }
        }
        
        if (_currentPlayer == null) {
          debugPrint('GameManager: Initialization failed - Player data could not be retrieved.');
          _isInitialized = false;
          notifyListeners();
          return;
        }
      }
      
      if (_currentPlayer != null) {
        _dailyMissions.clear();
        _workTimer?.cancel();
        _buffTimer?.cancel();
        
        debugPrint('GameManager: Loading missions (found ${_currentPlayer!.dailyMissionsData.length} in player data)...');
        if (_currentPlayer!.dailyMissionsData.isNotEmpty) {
          _dailyMissions = _currentPlayer!.dailyMissionsData
              .map((data) => DailyMission.fromMap(Map<String, dynamic>.from(data)))
              .toList();
          debugPrint('GameManager: Successfully loaded ${_dailyMissions.length} existing missions to memory.');
        }
        
        await _calculateOfflineRegen();
        _currentPlayer!.isWorking = false;
        
        _checkDailyReset(save: false);
        
        _setupConnectivityListener();
        WidgetsBinding.instance.addObserver(this);
        _isInitialized = true;
        
        _startBuffTimer();
        _startRegenTimer();
        
        if (!_isOffline) {
          AcademicService().checkAndDownloadBulkPdfs(_currentPlayer!);
          TriviaService.precacheCategories(_currentPlayer!.enabledTriviaCategories);
          FirestoreService().precacheAllLeaderboards();
        }
        
        notifyListeners();
      }
    } catch (e) {
      debugPrint('GameManager: FATAL INITIALIZATION ERROR: $e');
      _currentPlayer ??= DatabaseService.instance.getPlayer(uid);
      _isInitialized = _currentPlayer != null;
      if (_isInitialized) {
        WidgetsBinding.instance.addObserver(this);
        _startRegenTimer();
      }
      notifyListeners();
    }
  }

  // Setup listener for real-time connectivity changes to handle offline/online transitions
  void _setupConnectivityListener() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((ConnectivityResult result) {
      final wasOffline = _isOffline;
      final bool hasNetwork = result != ConnectivityResult.none;
      _isOffline = !hasNetwork;
      
      debugPrint('GameManager: Connectivity changed: $result (hasNetwork=$hasNetwork, wasOffline=$wasOffline, isOffline=$_isOffline)');
      
      if (wasOffline && !_isOffline) {
        debugPrint('GameManager: Connection restored. Syncing with cloud...');
        
        if (_currentPlayer != null) {
          syncWithCloud(_currentPlayer!.uid);
        } 
        
        if (_currentPlayer != null) {
          TriviaService.precacheCategories(_currentPlayer!.enabledTriviaCategories);
          
          AcademicService().checkAndDownloadBulkPdfs(_currentPlayer!);

          FirestoreService().precacheAllLeaderboards();
        }
        
        _connectionController.add(true);
      } else if (!wasOffline && _isOffline) {
        debugPrint('GameManager: Connection lost. Switching to offline mode.');
        _connectionController.add(false);
      }
      
      notifyListeners();
    });
  }
  
  Future<void> createNewPlayer({
    required String uid,
    required String email,
    required String username,
  }) async {
    _dailyMissions = [];
    _workTimer?.cancel();
    _buffTimer?.cancel();
    
    _currentPlayer = await DatabaseService.instance.createPlayer(
      uid: uid,
      email: email,
      username: username,
    );
        
    WidgetsBinding.instance.addObserver(this);
    _isInitialized = true;
    
    _currentPlayer!.lastMissionReset = DateTime.now();
    generateDailyMissions(save: true);
    
    _startBuffTimer();
    _startRegenTimer();
    
    notifyListeners();
  }

  Future<void> cleanup() async {
    _isLoggingOut = true;
    if (_currentPlayer != null) {
      debugPrint('GameManager: Performing final sync and cleanup...');
      _currentPlayer!.isWorking = false;
      _currentPlayer!.lastOnlineTime = DateTime.now();
      
    try {
      if (!_isOffline) {
        await _saveCurrentPlayer(wait: true).timeout(const Duration(seconds: 5));
      } else {
        await _saveCurrentPlayer(wait: false);
      }
    } catch (e) {
      debugPrint('GameManager: Final save during cleanup had issues (possibly offline): $e');
      await _saveCurrentPlayer(wait: false);
    }
  }
    
    _workTimer?.cancel();
    _buffTimer?.cancel();
    _connectivitySubscription?.cancel();
    _currentPlayer = null;
    _dailyMissions = [];
    _isInitialized = false;
    _isLoggingOut = false;
    WidgetsBinding.instance.removeObserver(this);
    
    notifyListeners();
    debugPrint('GameManager: Session cleanup completed.');
  }
  
  Future<bool> changeUsername(String newUsername) async {
    if (_currentPlayer == null) return false;
    
    const double cost = 50000;
    if (_currentPlayer!.money < cost) return false;
    
    _currentPlayer!.money -= cost;
    _currentPlayer!.username = newUsername;
    _currentPlayer!.lastUpdated = DateTime.now();
    
    await _saveCurrentPlayer();
    notifyListeners();
    return true;
  }
  
  Future<bool> syncWithCloud(String uid) async {
    try {
      debugPrint('GameManager: SyncWithCloud Requested for $uid');
      
      final syncedPlayer = await DatabaseService.instance.syncWithCloud(uid);
      
      if (syncedPlayer != null) {
        _currentPlayer = syncedPlayer;
        
        _dailyMissions.clear();
        if (_currentPlayer!.dailyMissionsData.isNotEmpty) {
           _dailyMissions = _currentPlayer!.dailyMissionsData
              .map((data) => DailyMission.fromMap(Map<String, dynamic>.from(data)))
              .toList();
           debugPrint('GameManager: Sync Succeeded. Loaded ${_dailyMissions.length} missions.');
        } else {
           _dailyMissions = [];
           debugPrint('GameManager: Sync Succeeded but no missions found in cloud.');
        }
        
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('GameManager: Sync Failed: $e');
      return false;
    }
  }
  
  // ============================================================================
  // FITUR: OFFLINE ENERGY REGENERATION
  // Menghitung energi yang diperoleh selama pemain offline (1% per 3 menit).
  // Methods:
  //   - _calculateOfflineRegen()   : Hitung & tambah energi berdasarkan durasi offline
  // ============================================================================
  
  Future<void> _calculateOfflineRegen({bool save = true}) async {
    if (_currentPlayer == null) return;
    
    final now = DateTime.now();
    final lastOnline = _currentPlayer!.lastOnlineTime;
    
    final secondsOffline = now.difference(lastOnline).inSeconds;
    if (secondsOffline <= 0) return;
    
    final maxOfflineSeconds = (GameBalance.maxOfflineRegenHours * 3600).toInt();
    final cappedSeconds = secondsOffline > maxOfflineSeconds 
        ? maxOfflineSeconds 
        : secondsOffline;
    
    final intervals = cappedSeconds ~/ GameBalance.offlineRegenIntervalSeconds;
    if (intervals > 0) {
      final regenAmount = intervals * GameBalance.offlineRegenAmount;
      final oldEnergy = _currentPlayer!.energy;
      
      _currentPlayer!.energy = (_currentPlayer!.energy + regenAmount).clamp(GameBalance.energyMinimum, GameBalance.energyMaximum);
      
      _currentPlayer!.lastOnlineTime = now;
      
      if (save) {
        await _saveCurrentPlayer();
      }
      
      final actualRegen = _currentPlayer!.energy - oldEnergy;
      final minutesOfflineInt = cappedSeconds ~/ 60;
      debugPrint('Offline Regen: $minutesOfflineInt menit offline → +$actualRegen% energy');
    }
  }
  
  // ============================================================================
  // FITUR: APP LIFECYCLE & BACKGROUND SYNC
  // Menangani transisi app (background/resume) untuk menjaga konsistensi data.
  // Methods:
  //   - didChangeAppLifecycleState(): Handler pause/resume (energy regen + cloud sync)
  //   - _startRegenTimer()          : Timer 1 detik untuk countdown regenerasi energi
  // ============================================================================

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (!_isInitialized || _currentPlayer == null) return;

    if (state == AppLifecycleState.paused) {
      debugPrint('GameManager: App Background/Paused - Stopping active work...');
      _currentPlayer!.lastOnlineTime = DateTime.now();
      
      _regenTimer?.cancel();
      
      if (_currentPlayer!.isWorking) {
        stopWorking();
      }
      
      await _saveCurrentPlayer();
    } else if (state == AppLifecycleState.resumed) {
      debugPrint('GameManager: App Resumed - Syncing state...');
      
      final now = DateTime.now();
      final secondsPassed = now.difference(_currentPlayer!.lastOnlineTime).inSeconds;
      
      if (secondsPassed > 0) {
        final totalGained = secondsPassed ~/ GameBalance.offlineRegenIntervalSeconds;
        if (totalGained > 0) {
          _currentPlayer!.energy = (_currentPlayer!.energy + totalGained).clamp(GameBalance.energyMinimum, GameBalance.energyMaximum);
        }
        
        final remainder = secondsPassed % GameBalance.offlineRegenIntervalSeconds;
        _secondsUntilNextRegen -= remainder;
        
        if (_secondsUntilNextRegen <= 0) {
          _secondsUntilNextRegen += GameBalance.offlineRegenIntervalSeconds;
          if (_currentPlayer!.energy < GameBalance.energyMaximum) {
            _currentPlayer!.energy = (_currentPlayer!.energy + 1).clamp(GameBalance.energyMinimum, GameBalance.energyMaximum);
          }
        }
      }
      
      _currentPlayer!.lastOnlineTime = now;

      await DatabaseService.instance.saveStats(_currentPlayer!);

      _checkDailyReset(save: false);
      
      await syncWithCloud(_currentPlayer!.uid);
      
      _startRegenTimer();
      notifyListeners();
      debugPrint('GameManager: Resumed. Next regen in $_secondsUntilNextRegen s.');
    }
  }

  void _startRegenTimer() {
    _regenTimer?.cancel();
    _regenTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_currentPlayer == null) return;

      if (_currentPlayer!.energy >= 100) {
        _secondsUntilNextRegen = GameBalance.offlineRegenIntervalSeconds;
        return;
      }

      _secondsUntilNextRegen--;
      
      if (_secondsUntilNextRegen <= 0) {
        _secondsUntilNextRegen = GameBalance.offlineRegenIntervalSeconds;
      }
      
      notifyListeners();
    });
  }

  // ============================================================================
  // FITUR: BUFF SYSTEM (Kantin - Bagian Backend)
  // Mengelola buff (bonus reward) dari makanan kantin: timer & expiry.
  // Buff berlaku untuk: Arcade earnings, Mission reward money.
  // Buff TIDAK berlaku untuk: Side Job income.
  // Methods:
  //   - _startBuffTimer()    : Timer periodik (10 detik) untuk cek expiry buff
  //   - _checkBuffExpiry()   : Cek & reset buff jika sudah expired
  //   - restoreEnergy()      : Restore energi manual (dari reward/item)
  // ============================================================================

  void _startBuffTimer() {
    _buffTimer?.cancel();
    _buffTimer = Timer.periodic(const Duration(seconds: 10), (_) => _checkBuffExpiry());
  }

  void _checkBuffExpiry() {
    if (_currentPlayer == null) return;
    
    bool changed = false;
    final now = DateTime.now();

    if (_currentPlayer!.isRewardBonusActive) {
      if (_currentPlayer!.rewardExpiry != null && now.isAfter(_currentPlayer!.rewardExpiry!)) {
        _currentPlayer!.rewardBonus = 0;
        _currentPlayer!.rewardExpiry = null;
        changed = true;
      }
    }

    if (changed) {
      _saveStats();
      notifyListeners();
    }
  }

  Future<void> restoreEnergy(double amount) async {
    if (_currentPlayer == null) return;
    
    _currentPlayer!.energy = (_currentPlayer!.energy + amount).clamp(GameBalance.energyMinimum, GameBalance.energyMaximum);
    await _saveStats();
    notifyListeners();
  }
  
  // ============================================================================
  // FITUR: SIDE JOB (Kerja Sampingan)
  // Mengelola karir sampingan pemain: unlock level, mulai/stop kerja, income per menit.
  // Career Path: none → ojol → jualanOnline → investasi
  // Methods:
  //   - unlockSideJob()       : Unlock level pekerjaan baru (deduct biaya + award trophy)
  //   - startWorking()        : Mulai sesi kerja (timer 1 menit)
  //   - _onWorkMinutePassed() : Handler per menit: income, energy cost, failure check
  //   - stopWorking()         : Stop kerja, cancel timer
  // ============================================================================
  
  Future<bool> unlockSideJob(SideJobLevel level) async {
    if (_currentPlayer == null) return false;
    
    final cost = sideJobDataMap[level]!.upgradeCost;
    if (_currentPlayer!.money < cost) return false;
    
    _currentPlayer!.money -= cost;
    _currentPlayer!.sideJobLevel = level;
    
    if (level != SideJobLevel.ojol) {
      await addTrophies(GameBalance.trophiesPerUpgrade);
    }
    
    await _saveCurrentPlayer();
    notifyListeners();
    return true;
  }
  
  void startWorking() async {
    if (_currentPlayer == null) return;
    if (!_currentPlayer!.canWorkToday()) return;

    
    _currentPlayer!.isWorking = true;
    _currentPlayer!.lastWorkDate = DateTime.now();
    _currentPlayer!.lastUpdated = DateTime.now();
    
    _workTimer?.cancel();
    _workTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _onWorkMinutePassed(),
    );
    
    await _saveCareer();
    notifyListeners();
  }
  
  void _onWorkMinutePassed() async {
    if (_currentPlayer == null || !_currentPlayer!.isWorking) {
      _workTimer?.cancel();
      return;
    }
    
    final jobData = _currentPlayer!.currentSideJobData;
    
    if (_currentPlayer!.workMinutesToday >= jobData.maxWorkMinutesPerDay) {
      stopWorking();
      return;
    }
    
    bool success = true;
    if (jobData.failureChance > 0) {
      success = DateTime.now().millisecondsSinceEpoch % 10 >= (jobData.failureChance * 10).round();
    }
    
    if (success) {
      _currentPlayer!.money += jobData.incomePerMinute;
      _currentPlayer!.workMinutesToday++;
      _currentPlayer!.lastUpdated = DateTime.now();
      updateMissionProgress(MissionType.sideJobEarnings, jobData.incomePerMinute.toInt());
      updateMissionProgress(MissionType.sideJobDuration, 1);
    }
    
    if (jobData.energyCostPerMinute > 0) {
      _currentPlayer!.energy -= jobData.energyCostPerMinute;
      if (_currentPlayer!.energy < GameBalance.energyMinimum) {
        _currentPlayer!.energy = GameBalance.energyMinimum;
      }
      if (_currentPlayer!.energy <= 10) {
        stopWorking();
        return;
      }
    }
    
    await _saveStats();
    await _saveCareer();
    notifyListeners();
  }
  
  void stopWorking() async {
    if (_currentPlayer == null) return;
    
    _currentPlayer!.isWorking = false;
    _currentPlayer!.lastUpdated = DateTime.now();
    _workTimer?.cancel();
    
    await _saveCareer();
    notifyListeners();
  }
  
  // ============================================================================
  // FITUR: CANTEEN (Kantin - Pembelian Makanan)
  // Mengelola pembelian makanan: validasi saldo, restore energi, apply buff.
  // Methods:
  //   - buyFood() : Beli makanan → deduct money → restore energy → apply reward buff
  // ============================================================================
  
  Future<bool> buyFood(FoodData food) async {
    if (_currentPlayer == null) return false;
    
    if (_currentPlayer!.money < food.price) return false;
    
    if (food.rewardBonus != null && _currentPlayer!.isRewardBonusActive) {
      return false;
    }

    _currentPlayer!.money -= food.price;
    
    _currentPlayer!.energy = (_currentPlayer!.energy + food.energyRestore).clamp(GameBalance.energyMinimum, GameBalance.energyMaximum);
    _currentPlayer!.lastUpdated = DateTime.now();

    if (food.rewardBonus != null && food.durationMinutes != null) {
      _currentPlayer!.rewardBonus = food.rewardBonus!;
      _currentPlayer!.rewardExpiry = DateTime.now().add(Duration(minutes: food.durationMinutes!));
    }
    
    await _saveStats();
    notifyListeners();
    return true;
  }
  
  // ============================================================================
  // FITUR: ECONOMY SYSTEM (Trophy, Money, Energy — Shared/Arcade)
  // Method utilitas untuk pengelolaan ekonomi game yang digunakan lintas fitur.
  // Methods:
  //   - addTrophies()       : Tambah trophy + update mission progress
  //   - deductEnergy()      : Kurangi energi (clamp min-max)
  //   - startArcadeGame()   : Entry point arcade kemudian deduct 10 energy
  //   - addMoney()          : Tambah uang (dengan buff multiplier jika aktif)
  //   - addArcadeReward()   : Tambah reward arcade (money + mission tracking)
  //   - spendMoney()        : Kurangi uang (validasi saldo)
  // ============================================================================
  
  Future<void> addTrophies(int amount) async {
    if (_currentPlayer == null) return;
    _currentPlayer!.trophies += amount;
    _currentPlayer!.lastUpdated = DateTime.now();
    if (amount > 0) {
      updateMissionProgress(MissionType.trophyGain, amount);
    }
    await _saveStats(); 
    notifyListeners();
  }

  Future<bool> deductEnergy(double amount) async {
    if (_currentPlayer == null) return false;
    if (_currentPlayer!.energy < amount) return false;
    
    _currentPlayer!.energy = (_currentPlayer!.energy - amount).clamp(GameBalance.energyMinimum, GameBalance.energyMaximum);
    _currentPlayer!.lastUpdated = DateTime.now();
    await _saveStats();
    notifyListeners();
    return true;
  }

  Future<bool> startArcadeGame() async {
    if (_currentPlayer == null) return false;
    if (_currentPlayer!.energy < GameBalance.arcadeEnergyCost) return false;
    
    return await deductEnergy(GameBalance.arcadeEnergyCost);
  }
  
  Future<void> addMoney(double amount) async {
    if (_currentPlayer == null) return;
    
    double finalAmount = amount;
    if (_currentPlayer!.isRewardBonusActive) {
      finalAmount = amount * (1 + _currentPlayer!.rewardBonus);
    }
    
    _currentPlayer!.money += finalAmount;
    _currentPlayer!.lastUpdated = DateTime.now();
    await _saveStats();
    notifyListeners();
  }
  
  Future<void> addArcadeReward({required double money, required int score}) async {
    if (_currentPlayer == null) return;
    
    if (money > 0) {
       double finalAmount = money;
       if (_currentPlayer!.isRewardBonusActive) {
         finalAmount = money * (1 + _currentPlayer!.rewardBonus);
       }
       _currentPlayer!.money += finalAmount;
       _currentPlayer!.lastUpdated = DateTime.now();
       updateMissionProgress(MissionType.arcadeEarnings, money.toInt());
    }
    
    if (score > 0) {
      updateMissionProgress(MissionType.arcadeScore, score);
    }
    
    await _saveStats();
    notifyListeners();
  }
  
  Future<bool> spendMoney(double amount) async {
    if (_currentPlayer == null) return false;
    if (_currentPlayer!.money < amount) return false;
    
    _currentPlayer!.money -= amount;
    _currentPlayer!.lastUpdated = DateTime.now();
    await _saveStats();
    notifyListeners();
    return true;
  }
  
  // ============================================================================
  // FITUR: DAILY MISSION (Misi Harian)
  // Mengelola misi harian: generate, track progress, claim reward, daily reset.
  // Reset otomatis setiap jam 06:00 (lokal, tidak butuh internet).
  // Methods:
  //   - _checkDailyReset()        : Cek apakah reset harian perlu dilakukan
  //   - generateDailyMissions()   : Generate 3 misi unik (weighted random)
  //   - _saveMissionsToPlayer()   : Sync misi dari memory ke player data
  //   - _generateRandomReward()   : Random reward: 50% money, 30% trophy, 20% energy
  //   - updateMissionProgress()   : Update progress misi saat aksi dilakukan
  //   - claimMissionReward()      : Klaim reward misi yang sudah completed
  //   - updateTriviaCategories()  : Update kategori trivia aktif + trigger pre-cache
  // ============================================================================

  void _checkDailyReset({bool save = true}) {
    if (_currentPlayer == null) return;
    
    final now = DateTime.now();
    final lastReset = _currentPlayer!.lastMissionReset;
    
    final today6AM = DateTime(now.year, now.month, now.day, 6, 0, 0);
    final targetResetTime = now.hour < 6 
        ? today6AM.subtract(const Duration(days: 1)) 
        : today6AM;

    debugPrint('=== _checkDailyReset DEBUG ===');
    debugPrint('  UID: ${_currentPlayer!.uid}');
    debugPrint('  now: $now (hour=${now.hour})');
    debugPrint('  targetResetTime: $targetResetTime');
    debugPrint('  lastReset: $lastReset');
    debugPrint('  _dailyMissions.length: ${_dailyMissions.length}');
    debugPrint('  dailyMissionsData.length: ${_currentPlayer!.dailyMissionsData.length}');

    if (lastReset == null || lastReset.isBefore(targetResetTime.subtract(const Duration(seconds: 5)))) {
      debugPrint('GameManager: Time-based mission reset triggered (lastReset=$lastReset).');
      _currentPlayer!.lastMissionReset = targetResetTime;
      
      _currentPlayer!.workMinutesToday = 0;
      
      generateDailyMissions(save: save);
    } else if (_dailyMissions.isEmpty && _currentPlayer!.dailyMissionsData.isNotEmpty) {
      _dailyMissions = _currentPlayer!.dailyMissionsData
          .map((data) => DailyMission.fromMap(Map<String, dynamic>.from(data)))
          .toList();
    } else if (_dailyMissions.isEmpty) {
      debugPrint('GameManager: First-time mission generation (new account).');
      generateDailyMissions(save: save);
    }
  }

  void generateDailyMissions({bool save = true}) {
    _dailyMissions.clear();
    
    final weights = {
      MissionType.academicActivity: 0.40,
      MissionType.arcadeScore: 0.10,
      MissionType.arcadeEarnings: 0.10,
      MissionType.arcadeComplete: 0.10,
      MissionType.sideJobEarnings: 0.10,
      MissionType.sideJobDuration: 0.10,
      MissionType.trophyGain: 0.10,
    };

    final random = Random();
    final List<MissionType> selectedTypes = [];

    MissionType pickMission() {
      double totalWeight = 0;
      for (var weight in weights.values) {
        totalWeight += weight;
      }

      double roll = random.nextDouble() * totalWeight;
      double current = 0;

      for (var entry in weights.entries) {
        current += entry.value;
        if (roll <= current) {
          return entry.key;
        }
      }
      return MissionType.academicActivity; 
    }

    while (selectedTypes.length < 3) {
      final type = pickMission();
      if (!selectedTypes.contains(type)) {
        selectedTypes.add(type);
      }
    }

    for (var i = 0; i < selectedTypes.length; i++) {
      final type = selectedTypes[i];
      final id = '${DateTime.now().millisecondsSinceEpoch}_$i';
      
      switch (type) {
        case MissionType.academicActivity:
          _dailyMissions.add(DailyMission(
            id: id,
            type: type,
            description: 'Complete 1 Academic Activity',
            targetValue: 1,
            reward: _generateRandomReward(),
          ));
          break;
        case MissionType.arcadeScore:
          _dailyMissions.add(DailyMission(
            id: id,
            type: type,
            description: 'Get an 80% score in Arcade',
            targetValue: 1, 
            reward: _generateRandomReward(),
          ));
          break;
        case MissionType.trophyGain:
          _dailyMissions.add(DailyMission(
            id: id,
            type: type,
            description: 'Collect 20 Trophies',
            targetValue: 20,
            reward: _generateRandomReward(),
          ));
          break;
        case MissionType.sideJobEarnings:
          _dailyMissions.add(DailyMission(
            id: id,
            type: type,
            description: 'Earn Rp 50K from Side Jobs',
            targetValue: 50000,
            reward: _generateRandomReward(),
          ));
          break;
        case MissionType.arcadeEarnings:
          _dailyMissions.add(DailyMission(
            id: id,
            type: type,
            description: 'Earn Rp 50K from Arcade',
            targetValue: 50000,
            reward: _generateRandomReward(),
          ));
          break;
        case MissionType.arcadeComplete:
          _dailyMissions.add(DailyMission(
            id: id,
            type: type,
            description: 'Complete 3 Arcade Games',
            targetValue: 3,
            reward: _generateRandomReward(),
          ));
          break;
        case MissionType.sideJobDuration:
          _dailyMissions.add(DailyMission(
            id: id,
            type: type,
            description: 'Work Side Jobs for 10 Minutes',
            targetValue: 10,
            reward: _generateRandomReward(),
          ));
          break;
      }
    }
    
    _saveMissionsToPlayer(save: save);
    notifyListeners();
  }
  
  void _saveMissionsToPlayer({bool save = true}) async {
    if (_currentPlayer == null) return;
    _currentPlayer!.dailyMissionsData = _dailyMissions.map((m) => m.toMap()).toList();
    if (save) {
      await _saveCurrentPlayer();
    }
    debugPrint('GameManager: Updated missions in memory ${save ? "(and saved)" : "(save deferred)"}');
  }

  MissionReward _generateRandomReward() {
    final random = Random();
    final roll = random.nextDouble();
    
    if (roll < 0.5) {
      return MissionReward(type: RewardType.money, value: (30000 + (random.nextInt(51) * 1000)).toDouble());
    } else if (roll < 0.8) {
      return MissionReward(type: RewardType.trophy, value: 5 + random.nextInt(11).toDouble());
    } else {
      return MissionReward(type: RewardType.energy, value: 20 + random.nextInt(21).toDouble());
    }
  }

  Future<void> updateMissionProgress(MissionType type, int value) async {
    bool anyCompleted = false;
    _currentPlayer?.lastUpdated = DateTime.now();
    for (var mission in _dailyMissions) {
      if (mission.isCompleted || mission.isClaimed) continue;
      
      if (mission.type == type) {
        if (type == MissionType.arcadeScore) {
          if (value >= 80) {
            mission.currentValue = 1;
            anyCompleted = true;
          }
        } else if (type == MissionType.arcadeComplete) {
          mission.currentValue += value;
          if (mission.currentValue >= mission.targetValue) {
            mission.currentValue = mission.targetValue;
            anyCompleted = true;
          }
        } else {
          mission.currentValue += value;
          if (mission.currentValue >= mission.targetValue) {
            mission.currentValue = mission.targetValue;
            anyCompleted = true;
          }
        }
      }
    }
    
    if (anyCompleted || value > 0) {
      _saveMissionsToPlayer();
      _saveStats(); 
      notifyListeners();
    }
  }

  Future<void> claimMissionReward(DailyMission mission) async {
    if (_currentPlayer == null || !mission.isCompleted || mission.isClaimed) return;
    
    _currentPlayer!.lastUpdated = DateTime.now();
    mission.isClaimed = true;
    final reward = mission.reward;
    
    if (reward != null) {
      switch (reward.type) {
        case RewardType.money:
          await addMoney(reward.value);
          break;
        case RewardType.trophy:
          await addTrophies(reward.value.toInt());
          break;
        case RewardType.energy:
          await restoreEnergy(reward.value);
          break;
        default:
          break;
      }
    }
    
    _saveMissionsToPlayer();
    notifyListeners();
  }

  Future<void> updateTriviaCategories(List<String> categories) async {
    if (_currentPlayer == null) return;
    _currentPlayer!.enabledTriviaCategories = categories;
    _currentPlayer!.lastUpdated = DateTime.now();
    await _saveStats(); 
    
    if (!_isOffline) {
      TriviaService.precacheCategories(categories);
    }
    
    notifyListeners();
  }

  // ============================================================================
  // FITUR: ACADEMIC (Sistem Akademik)
  // Mengelola seluruh alur akademik: SPP, belajar, quiz, ujian, hingga kelulusan.
  // Alur: SPP Payment → Pre-Test → Sub-Chapters → Review → Final Exam → Finish Semester
  // Methods:
  //   - paySpp()               : Bayar SPP, advance semester, trigger download PDF
  //   - startSubChapter()      : Mulai belajar sub-chapter (deduct energy, award trophy)
  //   - completeReviewSession(): Tandai review session selesai
  //   - finalizeCourseGrade()  : Finalize grade individual course, trigger GPA update
  //   - submitQuizResult()     : Submit hasil quiz/exam (record attempt, integrity hash)
  //   - refreshAcademicStats() : Recalculate IP per semester & IPK kumulatif
  //   - advanceSemester()      : Finalize semester: lock grades, accumulate SKS
  // ============================================================================
  
  Future<bool> paySpp() async {
    if (_currentPlayer == null) return false;

    final currentSem = _currentPlayer!.currentSemester;
    final academicService = AcademicService();
    final currentSemesterCourses = await academicService.getCoursesForSemester(currentSem);
    
    bool isCurrentFinishedAndFinalized = false;
    if (currentSem != Semester.s0) {
      final isCompleted = _currentPlayer!.isSemesterCompleted(currentSemesterCourses);
      final isFinalized = currentSemesterCourses.every((c) => 
          _currentPlayer!.academicProgress[c.id]?.isFinalized ?? false);
      
      if (isCompleted && isFinalized && currentSem != Semester.s7) {
        isCurrentFinishedAndFinalized = true;
      }
    }

    if (_currentPlayer!.currentSemester == Semester.s0) {
      _currentPlayer!.currentSemester = Semester.s1;
      debugPrint('GameManager: Initial SPP paid. Advanced from S0 to S1.');
    } else if (isCurrentFinishedAndFinalized) {
      final nextSem = Semester.values[_currentPlayer!.currentSemester.index + 1];
      _currentPlayer!.currentSemester = nextSem;
      debugPrint('GameManager: SPP paid for next semester. Advanced to ${nextSem.name.toUpperCase()}.');
    }

    _currentPlayer!.money -= GameBalance.sppCost;
    _currentPlayer!.isSppPaid = true;
    _currentPlayer!.isKrsRegistered = true;
    _currentPlayer!.lastUpdated = DateTime.now();
    
    await refreshAcademicStats();
    await _saveCurrentPlayer();

    AcademicService().checkAndDownloadBulkPdfs(_currentPlayer!);

    notifyListeners();
    return true;
  }
  
  Future<bool> startSubChapter(String courseId, String subChapterId) async {
    if (_currentPlayer == null) return false;
    if (_currentPlayer!.energy < GameBalance.energyCostPerSubChapter) return false;
    
    _currentPlayer!.energy -= GameBalance.energyCostPerSubChapter;
    _currentPlayer!.lastUpdated = DateTime.now();
    
    final progress = _currentPlayer!.academicProgress[courseId] ?? CourseProgress();
    if (!progress.completedSubChapterIds.contains(subChapterId)) {
      progress.completedSubChapterIds.add(subChapterId);
      await addTrophies(GameBalance.trophiesPerStudySession);
      updateMissionProgress(MissionType.academicActivity, 1);
    }
    _currentPlayer!.academicProgress[courseId] = progress;
    
    await _saveStats();
    await _saveAcademic();
    notifyListeners();
    return true;
  }
  Future<void> completeReviewSession(String courseId) async {
    if (_currentPlayer == null) return;
    
    final progress = _currentPlayer!.academicProgress[courseId] ?? CourseProgress();
    if (!progress.isReviewSessionDone) {
      progress.isReviewSessionDone = true;
      _currentPlayer!.academicProgress[courseId] = progress;
      _currentPlayer!.lastUpdated = DateTime.now();
      await _saveAcademic(); 
      notifyListeners();
    }
  }
  Future<void> finalizeCourseGrade(String courseId) async {
    if (_currentPlayer == null) return;
    
    final progress = _currentPlayer!.academicProgress[courseId] ?? CourseProgress();
    if (!progress.isFinalized) {
      progress.isFinalized = true;
      _currentPlayer!.academicProgress[courseId] = progress;
      _currentPlayer!.lastUpdated = DateTime.now();
      
      await refreshAcademicStats();
      
      await _saveAcademic(); 
      notifyListeners();
    }
  }

  Future<void> submitQuizResult({
    required String courseId, 
    String? subChapterId, 
    required double scorePercent,
    required int totalSubChapters,
    required String type,
    int? durationSeconds,
  }) async {
    if (_currentPlayer == null) return;
    
    // Formula: hash = base64(userId + score + timestamp + duration)
    final String rawIntegritySource = '${_currentPlayer!.uid}_${scorePercent.toStringAsFixed(2)}_${DateTime.now().millisecondsSinceEpoch}_$durationSeconds';
    final String integrityHash = 'v1_${rawIntegritySource.hashCode.toRadixString(16)}';

    final progress = _currentPlayer!.academicProgress[courseId] ?? CourseProgress();
    
    final attempt = QuizAttempt(
      score: scorePercent, 
      timestamp: DateTime.now(),
      durationSeconds: durationSeconds,
      integrityHash: integrityHash,
      isValid: true, 
    );
    _currentPlayer!.lastUpdated = DateTime.now();

    if (type == 'PRE-TEST') {
      progress.preTestHistory.add(attempt);
      
      if (scorePercent > (progress.preTestScore ?? 0)) {
        progress.preTestScore = scorePercent;
      }

      progress.isPreTestPassed = true;
      await addTrophies(GameBalance.trophiesPerPreTest);
      updateMissionProgress(MissionType.academicActivity, 1);
    } else if (type == 'FINAL EXAM') {
      if (progress.isFinalExamPassed || progress.finalExamScore != null) return;

      progress.finalExamHistory.add(attempt);
      progress.finalExamScore = scorePercent;
      
      if (!progress.isFinalExamPassed) {
        await addTrophies(GameBalance.trophiesPerExamPass);
      }
      progress.isFinalExamPassed = true;
      progress.isCoursePassed = true;
      updateMissionProgress(MissionType.academicActivity, 1);
      
      debugPrint('GameManager: Final Exam Submitted. Integrity Hash: $integrityHash | Duration: ${durationSeconds}s');
    } else if (subChapterId != null) {
      final attempts = progress.quizHistory[subChapterId] ?? [];
      attempts.add(attempt);
      progress.quizHistory[subChapterId] = attempts;
      
      final currentBest = progress.quizScores[subChapterId] ?? 0;
      if (scorePercent > currentBest) {
        progress.quizScores[subChapterId] = scorePercent;
      }

      updateMissionProgress(MissionType.academicActivity, 1);

      if (scorePercent >= 0.7 && currentBest < 0.7) {
        await addTrophies(GameBalance.trophiesPerStudySession);
      }

      if (!progress.completedSubChapterIds.contains(subChapterId)) {
        progress.completedSubChapterIds.add(subChapterId);
      }
    }

    _currentPlayer!.academicProgress[courseId] = progress;
    
    await _saveCurrentPlayer();
    notifyListeners();
  }

  Future<void> refreshAcademicStats() async {
    if (_currentPlayer == null) return;

    final currentSemIndex = _currentPlayer!.currentSemester.index;
    final academicService = AcademicService();
    
    for (int i = 0; i <= currentSemIndex; i++) {
      final sem = Semester.values[i];
      final semesterCourses = await academicService.getCoursesForSemester(sem);
      
      final ip = _currentPlayer!.calculateSemesterIP(semesterCourses);
      
      while (_currentPlayer!.ipPerSemester.length <= i) {
        _currentPlayer!.ipPerSemester.add(0.0);
      }
      _currentPlayer!.ipPerSemester[i] = ip;
    }
    
    _currentPlayer!.updateCumulativeGPA();
    
    debugPrint('GameManager: Stats refreshed up to Sem ${currentSemIndex + 1}. IPK: ${_currentPlayer!.ipkKumulatif.toStringAsFixed(2)}');
  }

  Future<bool> advanceSemester() async {
    if (_currentPlayer == null) return false;
    
    final currentSem = _currentPlayer!.currentSemester;
    final semesterCourses = await AcademicService().getCoursesForSemester(currentSem);
    
    if (!_currentPlayer!.isSemesterCompleted(semesterCourses)) {
      return false;
    }

    bool isAlreadyFinalized = semesterCourses.isNotEmpty && 
        semesterCourses.every((c) => _currentPlayer!.academicProgress[c.id]?.isFinalized ?? false);
    
    if (isAlreadyFinalized) {
      debugPrint('GameManager: Semester already finalized. Skipping duplicate processing.');
      return true; 
    }

    int earnedSks = 0;
    for (var course in semesterCourses) {
      final progress = _currentPlayer!.academicProgress[course.id] ?? CourseProgress();
      if (progress.isCoursePassed) {
        progress.isFinalized = true;
        _currentPlayer!.academicProgress[course.id] = progress;
        earnedSks += course.sks;
      }
    }
    
    _currentPlayer!.lastUpdated = DateTime.now();
    
    _currentPlayer!.totalSks += earnedSks;

    if (currentSem == Semester.s7) {
      _currentPlayer!.isSertifikatS7 = true;
      _currentPlayer!.isGraduated = true;
    } else {
      await addTrophies(GameBalance.trophiesPerSemesterComplete);
      
      _currentPlayer!.isSppPaid = false;
      _currentPlayer!.isKrsRegistered = false;
    }
    
    await refreshAcademicStats();
    await _saveCurrentPlayer();
    notifyListeners();
    return true;
  }

  // ============================================================================
  // FITUR: DATABASE SAVING WRAPPERS (Penyimpanan Data — Granular)
  // Wrapper untuk menyimpan data ke Hive (lokal) + Firestore (cloud, fire-and-forget).
  // Strategi: Local-First — Hive selalu AWAIT, Firestore berjalan di background.
  // Methods:
  //   - _saveStats()          : Simpan stats (energy, money, trophies, buff, missions)
  //   - _saveCareer()         : Simpan career (job level, isWorking, minutes worked)
  //   - _saveAcademic()       : Simpan academic (semester, progress, IPK, SKS)
  //   - _saveCurrentPlayer()  : Full save ke SEMUA box + Firestore
  //   - _stopAllTimers()      : Cancel semua timer aktif
  // ============================================================================

  Future<void> _saveStats({bool wait = false}) async {
    if (_currentPlayer != null) {
      await DatabaseService.instance.saveStats(_currentPlayer!, wait: wait);
    }
  }

  Future<void> _saveCareer({bool wait = false}) async {
    if (_currentPlayer != null) {
      await DatabaseService.instance.saveCareer(_currentPlayer!, wait: wait);
    }
  }

  Future<void> _saveAcademic({bool wait = false}) async {
    if (_currentPlayer != null) {
      await DatabaseService.instance.saveAcademic(_currentPlayer!, wait: wait);
    }
  }

  Future<void> _saveCurrentPlayer({bool wait = false}) async {
    if (_currentPlayer != null && !_isLoggingOut) {
      // Sync missions to player model before saving
      _currentPlayer!.dailyMissionsData = _dailyMissions.map((m) => m.toMap()).toList();
      await DatabaseService.instance.savePlayer(_currentPlayer!, wait: wait);
    }
  }
  
  void _stopAllTimers() {
    _buffTimer?.cancel();
    _workTimer?.cancel();
  }
  

  @override
  void dispose() {
    _stopAllTimers();
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription?.cancel();
    _connectionController.close();
    super.dispose();
  }
}
