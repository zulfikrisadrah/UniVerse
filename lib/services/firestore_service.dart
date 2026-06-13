import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/player_model.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _playerCollection = 'players';
  static const String _leaderboardCacheBox = 'leaderboard_cache';

  // ============================================================================
  // FITUR: PLAYER DATA (Cloud CRUD & Sync Layer)
  // Sinkronisasi data pemain ke Firestore (cloud).
  // Strategi: Async Cloud Sync (Fire-and-Forget) dari DatabaseService/GameManager.
  // Methods:
  //   - savePlayer()          : Full save via Firestore Batch (identity + academic)
  //   - updateStats()         : Atomic update untuk money, trophies, energy (increment)
  //   - getDocument()         : Ambil raw document snapshot
  //   - getCloudLastUpdated() : Ambil timestamp lastUpdated saja (untuk sync check)
  //   - getPlayer()           : Reassemble PlayerModel lengkap dari Firestore
  // ============================================================================
  Future<void> savePlayer(PlayerModel player, {bool force = false}) async {
    try {
      final playerRef = _firestore.collection(_playerCollection).doc(player.uid);
      if (!force) {
        final cloudDoc = await playerRef.get(const GetOptions(source: Source.server));
        if (cloudDoc.exists && cloudDoc.data() != null) {
          final cloudData = cloudDoc.data()!;
          if (cloudData.containsKey('lastUpdated')) {
            final cloudTime = DateTime.parse(cloudData['lastUpdated']);
            if (cloudTime.isAfter(player.lastUpdated)) {
              print('FirestoreService: Cloud data is newer (${cloudTime.toIso8601String()}) than local (${player.lastUpdated.toIso8601String()}). Sync required.');
              throw Exception('CLOUD_DATA_NEWER');
            }
          }
        }
      }
      
      final batch = _firestore.batch();
      
      batch.set(playerRef, player.toMap(includeAcademic: false));
      
      final academicRef = playerRef.collection('academic');
      player.academicProgress.forEach((courseId, progress) {
        batch.set(academicRef.doc(courseId), progress.toMap());
      });
      
      await batch.commit();
      print('FirestoreService: Player data saved successfully for ${player.uid}');
    } catch (e) {
      print('Error saving player to Firestore: $e');
      rethrow;
    }
  }

  Future<void> updateStats(String uid, {double? money, int? trophies, double? energy}) async {
    try {
      final Map<String, dynamic> updates = {};
      if (money != null) updates['money'] = FieldValue.increment(money);
      if (trophies != null) updates['trophies'] = FieldValue.increment(trophies);
      if (energy != null) updates['energy'] = FieldValue.increment(energy);
      
      if (updates.isNotEmpty) {
        await _firestore.collection(_playerCollection).doc(uid).update(updates);
      }
    } catch (e) {
      print('Error performing atomic update: $e');
    }
  }

  Future<DocumentSnapshot?> getDocument(String uid) async {
    try {
      return await _firestore.collection(_playerCollection).doc(uid).get(const GetOptions(source: Source.server));
    } catch (e) {
      print('Error getting document: $e');
      return null;
    }
  }

  Future<DateTime?> getCloudLastUpdated(String uid) async {
    try {
      final playerDoc = await _firestore.collection(_playerCollection).doc(uid).get(const GetOptions(source: Source.server));
      if (!playerDoc.exists || playerDoc.data() == null) return null;

      final data = playerDoc.data()!;
      if (data.containsKey('lastUpdated')) {
        return DateTime.parse(data['lastUpdated']);
      }
      return null;
    } catch (e) {
      print('Error getting cloud timestamp: $e');
      return null;
    }
  }

  Future<PlayerModel?> getPlayer(String uid, {DocumentSnapshot? cachedDoc}) async {
    try {
      DocumentSnapshot playerDoc;
      if (cachedDoc != null && cachedDoc.exists) {
        playerDoc = cachedDoc;
      } else {
        playerDoc = await _firestore.collection(_playerCollection).doc(uid).get(const GetOptions(source: Source.server));
      }
      
      if (!playerDoc.exists || playerDoc.data() == null) return null;

      final academicSnapshot = await playerDoc.reference.collection('academic').get();
      
      final Map<String, dynamic> academicData = {};
      for (var doc in academicSnapshot.docs) {
        academicData[doc.id] = doc.data();
      }

      return PlayerModel.fromMap(playerDoc.data()! as Map<String, dynamic>, academicData: academicData);
    } catch (e) {
      print('Error getting player from Firestore: $e');
      return null;
    }
  }

  // ============================================================================
  // FITUR: LEADERBOARD (Global Rankings & Caching)
  // Mengelola pengambilan data ranking global dan mekanisme caching lokal.
  // Methods:
  //   - getLeaderboard()          : Fetch ranking (Online: Firestore + Cache, Offline: Hive)
  //   - _cacheLeaderboard()       : Simpan data ranking ke Hive (`leaderboard_cache`)
  //   - _getCachedLeaderboard()   : Baca ranking dari Hive cache
  //   - getLeaderboardCacheTime() : Ambil timestamp terakhir data di-cache
  //   - precacheAllLeaderboards() : Background sync untuk 3 kategori utama (Online)
  // ============================================================================
  Future<LeaderboardResult> getLeaderboard({int limit = 50, String orderBy = 'trophies', bool isOffline = false}) async {
    final cacheKey = 'leaderboard_$orderBy';
    
    if (isOffline) {
      final cachedPlayers = await _getCachedLeaderboard(cacheKey);
      return LeaderboardResult(players: cachedPlayers, isFromCache: true);
    }
    
    try {
      final snapshot = await _firestore
          .collection(_playerCollection)
          .orderBy(orderBy, descending: true)
          .limit(limit)
          .get();

      final players = snapshot.docs
          .map((doc) => PlayerModel.fromMap(doc.data()))
          .toList();
      
      await _cacheLeaderboard(cacheKey, players);
      
      return LeaderboardResult(players: players, isFromCache: false);
    } catch (e) {
      print('Error getting leaderboard from Firestore: $e');
      
      final cachedPlayers = await _getCachedLeaderboard(cacheKey);
      if (cachedPlayers.isNotEmpty) {
        return LeaderboardResult(players: cachedPlayers, isFromCache: true);
      }
      
      return LeaderboardResult(players: [], isFromCache: false);
    }
  }

  Future<void> _cacheLeaderboard(String key, List<PlayerModel> players) async {
    try {
      final box = await Hive.openBox(_leaderboardCacheBox);
      final data = players.map((p) => p.toMap()).toList();
      await box.put(key, data);
      await box.put('${key}_timestamp', DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      print('Error caching leaderboard: $e');
    }
  }

  Future<List<PlayerModel>> _getCachedLeaderboard(String key) async {
    try {
      final box = await Hive.openBox(_leaderboardCacheBox);
      final data = box.get(key);
      if (data != null && data is List) {
        return data.map((item) => PlayerModel.fromMap(Map<String, dynamic>.from(item))).toList();
      }
    } catch (e) {
      print('Error reading cached leaderboard: $e');
    }
    return [];
  }

  Future<DateTime?> getLeaderboardCacheTime(String orderBy) async {
    try {
      final box = await Hive.openBox(_leaderboardCacheBox);
      final timestamp = box.get('leaderboard_${orderBy}_timestamp');
      if (timestamp != null) {
        return DateTime.fromMillisecondsSinceEpoch(timestamp);
      }
    } catch (e) {
      print('Error reading cache timestamp: $e');
    }
    return null;
  }

  Future<void> precacheAllLeaderboards() async {
    try {
      print('FirestoreService: [PRECACHE] Starting bulk leaderboard sync...');
      final categories = ['trophies', 'ipkKumulatif', 'money'];
      
      for (final category in categories) {
        await getLeaderboard(limit: 20, orderBy: category, isOffline: false);
      }
      print('FirestoreService: [PRECACHE] Global rankings sync complete.');
    } catch (e) {
      print('FirestoreService: [PRECACHE] Failed to bulk sync leaderboards: $e');
    }
  }

  // ============================================================================
  // FITUR: ACADEMIC CONTENT (Curriculum Repository)
  // Mengambil data kurikulum (mata kuliah, sub-chapter) dari Firestore.
  // Methods:
  //   - getAcademicData() : Fetch `curriculum_v1` document dari `academic_content`
  // ============================================================================
  Future<List<Map<String, dynamic>>> getAcademicData() async {
    try {
      final doc = await _firestore.collection('academic_content').doc('curriculum_v1').get();
      
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        if (data.containsKey('courses')) {
          final courses = List<Map<String, dynamic>>.from(data['courses']);
          print('FirestoreService: Successfully fetched ${courses.length} courses from curriculum_v1');
          return courses;
        }
      }
      print('FirestoreService: curriculum_v1 exists but does not contain "courses" field');
      return [];
    } catch (e) {
      print('Error getting academic data from Firestore: $e');
      return [];
    }
  }
}


class LeaderboardResult {
  final List<PlayerModel> players;
  final bool isFromCache;
  
  LeaderboardResult({required this.players, required this.isFromCache});
}
