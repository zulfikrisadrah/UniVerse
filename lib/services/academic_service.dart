import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../models/academic_models.dart';
import '../models/game_constants.dart';
import '../models/player_model.dart';
import 'firestore_service.dart';

class AcademicService {
  static final AcademicService _instance = AcademicService._internal();
  factory AcademicService() => _instance;
  AcademicService._internal();

  List<Course>? _cachedCourses;
  static const String _currBoxName = 'curriculum_cache';
  final FirestoreService _firestore = FirestoreService();

  // ============================================================================
  // FITUR: CURRICULUM MANAGEMENT (Loading & Sync)
  // Mengelola data kurikulum akademik menggunakan 3-tier loading strategy.
  // Methods:
  //   - loadCourses()           : Main loader (Memory -> Hive -> Firestore)
  //   - refreshCourses()        : Force reload dari Firestore
  //   - syncWithFirestore()     : Fetch & cache kurikulum dari cloud
  //   - getCoursesForSemester() : Filter mata kuliah berdasarkan semester
  // ============================================================================
  Future<List<Course>> loadCourses({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCourses != null) return _cachedCourses!;

    if (!forceRefresh) {
      try {
        final box = Hive.box(_currBoxName);
        final List? cachedData = box.get('data');
        if (cachedData != null) {
          _cachedCourses = cachedData.map((e) => Course.fromMap(Map<String, dynamic>.from(e))).toList();
          syncWithFirestore();
          return _cachedCourses!;
        }
      } catch (e) {
        print('Error loading curriculum from cache: $e');
      }
    }

    print('AcademicService: Fetching from Firestore (forceRefresh: $forceRefresh)...');
    final success = await syncWithFirestore();
    if (success && _cachedCourses != null) {
      return _cachedCourses!;
    }

    return _cachedCourses ?? [];
  }

  Future<List<Course>> refreshCourses() async {
    return loadCourses(forceRefresh: true);
  }

  // SYNC: Retrieval of cloud-managed curriculum data from Firestore
  Future<bool> syncWithFirestore() async {
    try {
      print('AcademicService: Starting sync with Firestore...');
      final data = await _firestore.getAcademicData();
      
      if (data.isEmpty) {
        print('AcademicService: No data received from Firestore.');
        return false;
      }

      _cachedCourses = data.map((e) => Course.fromMap(e)).toList();

      final box = Hive.box(_currBoxName);
      await box.put('data', data);
      await box.put('last_sync', DateTime.now().toIso8601String());

      print('Firestore curriculum sync successful');
      return true;
    } catch (e) {
      print('Firestore curriculum sync failed: $e');
      return false;
    }
  }

  Directory? _appDocDir;

  // ============================================================================
  // FITUR: PDF MODULE MANAGEMENT (Local Storage)
  // Melakukan pengelolaan file PDF modul pembelajaran.
  // Methods:
  //   - getLocalPdfPath()   : Mendapatkan path file di filesystem lokal
  //   - isPdfDownloaded()   : Cek keberadaan file PDF di storage
  //   - transformPdfUrl()   : Konversi GitHub URL ke direct download link
  //   - downloadPdf()       : Download binary data PDF dan simpan ke disk
  // ============================================================================
  Future<String> getLocalPdfPath(String fileName) async {
    _appDocDir ??= await getApplicationDocumentsDirectory();
    final path = p.join(_appDocDir!.path, 'modules', fileName);
    return path;
  }

  Future<bool> isPdfDownloaded(String fileName) async {
    final path = await getLocalPdfPath(fileName);
    return File(path).existsSync();
  }

  String transformPdfUrl(String url) {
    if (url.contains('github.com') && url.contains('/blob/')) {
      return url.replaceFirst('github.com', 'raw.githubusercontent.com').replaceFirst('/blob/', '/');
    }
    return url;
  }

  Future<File?> downloadPdf(String url, String fileName) async {
    try {
      final directUrl = transformPdfUrl(url);
      print('AcademicService: Downloading PDF from $directUrl (original: $url)...');
      
      final response = await http.get(Uri.parse(directUrl)).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final contentType = response.headers['content-type'] ?? '';
        if (contentType.contains('text/html')) {
          print('AcademicService: Error - Received HTML instead of PDF. URL might be invalid or a web page.');
          return null;
        }

        final path = await getLocalPdfPath(fileName);
        final file = File(path);
        
        await file.parent.create(recursive: true);
        
        await file.writeAsBytes(response.bodyBytes);
        print('AcademicService: PDF saved to $path');
        return file;
      } else {
        print('AcademicService: Download failed with status ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('AcademicService: Error downloading PDF: $e');
      return null;
    }
  }

  Future<List<Course>> getCoursesForSemester(Semester semester) async {
    final all = await loadCourses();
    final targetSemesterInt = semester.index; 
    return all.where((c) => c.semester == targetSemesterInt).toList();
  }

  // ============================================================================
  // FITUR: PREDICTIVE PRE-FETCHING (Offline Readiness)
  // Otomatis download PDF modul untuk semester yang selesai, saat ini, dan mendatang.
  // Methods:
  //   - checkAndDownloadCurrentSemesterPdfs(): Trigger download sN, sN+1, dan history
  //   - downloadSemesterPdfs()               : Bulk download semua PDF per semester
  // ============================================================================
  Future<void> checkAndDownloadCurrentSemesterPdfs(PlayerModel player) async {
    debugPrint('AcademicService: [PREDICTIVE] Syncing current semester: ${player.currentSemester.name.toUpperCase()}');
    await downloadSemesterPdfs(player.currentSemester);
    
    final nextIndex = player.currentSemester.index + 1;
    if (nextIndex < Semester.values.length) {
      final nextSem = Semester.values[nextIndex];
      await downloadSemesterPdfs(nextSem);
    }
    
    for (int i = 1; i < player.currentSemester.index; i++) {
      final sem = Semester.values[i];
      debugPrint('AcademicService: [ARCHIVE] Syncing historical materials: ${sem.name.toUpperCase()}');
      await downloadSemesterPdfs(sem);
    }
  }

  Future<void> downloadSemesterPdfs(Semester semester) async {
    try {
      final courses = await getCoursesForSemester(semester);
      debugPrint('AcademicService: [BULK] Starting background download for ${semester.name.toUpperCase()}...');
      debugPrint('AcademicService: [BULK] Found ${courses.length} courses to check.');
      
      int downloadCount = 0;
      int skipCount = 0;

      for (var course in courses) {
        if (course.reviewPdfPath != null && course.reviewPdfPath!.startsWith('http')) {
          final fileName = '${course.id}_review.pdf';
          if (!await isPdfDownloaded(fileName)) {
            debugPrint('AcademicService: [BULK] Syncing Review for ${course.id}...');
            final file = await downloadPdf(course.reviewPdfPath!, fileName);
            if (file != null) downloadCount++;
          } else {
            skipCount++;
          }
        }
        
        for (var sub in course.subChapters) {
          if (sub.pdfPath != null && sub.pdfPath!.startsWith('http')) {
            final fileName = '${sub.id}.pdf';
            if (!await isPdfDownloaded(fileName)) {
              debugPrint('AcademicService: [BULK] Syncing SubChapter ${sub.id}...');
              final file = await downloadPdf(sub.pdfPath!, fileName);
              if (file != null) downloadCount++;
            } else {
              skipCount++;
            }
          }
        }
      }
      debugPrint('AcademicService: [BULK] Complete. Downloaded: $downloadCount, Already Cached: $skipCount.');
    } catch (e) {
      debugPrint('AcademicService: [BULK] Error: $e');
    }
  }
}
