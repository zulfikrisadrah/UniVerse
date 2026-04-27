import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:provider/provider.dart';
import '../../../services/game_manager.dart';
import '../../../services/academic_service.dart';
import '../../../models/academic_models.dart';
import '../../../models/game_constants.dart';
import 'package:url_launcher/url_launcher.dart';
import 'quiz_intro_screen.dart';

class ModuleScreen extends StatefulWidget {
  final Course course;
  final SubChapter? subChapter; // If null, acts as Review Session

  const ModuleScreen({super.key, required this.course, this.subChapter});

  @override
  State<ModuleScreen> createState() => _ModuleScreenState();
}

class _ModuleScreenState extends State<ModuleScreen> {
  bool _isUnlocked = false;
  bool _hasError = false;
  String? _errorMessage;
  String? _localPdfPath;
  bool _isDownloading = false;
  bool _allowNetworkFallback = false;
  bool _isCheckingLocal = true;

  bool get isReviewMode => widget.subChapter == null;
  String? get remotePdfUrl => isReviewMode ? widget.course.reviewPdfPath : widget.subChapter!.pdfPath;
  String get title => isReviewMode ? 'Review' : widget.subChapter!.title;
  String get fileName => isReviewMode ? '${widget.course.id}_review.pdf' : '${widget.subChapter!.id}.pdf';

  String get displayFileName {
    if (remotePdfUrl != null) {
      try {
        final uri = Uri.parse(remotePdfUrl!);
        if (uri.pathSegments.isNotEmpty) {
          final last = uri.pathSegments.last;
          if (last.isNotEmpty && last.endsWith('.pdf')) return last;
        }
      } catch (_) {}
    }
    return fileName;
  }

  @override
  void initState() {
    super.initState();
    final gm = Provider.of<GameManager>(context, listen: false);
    
    if (isReviewMode) {
      _isUnlocked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        gm.completeReviewSession(widget.course.id);
      });
    } else {
      final progress = gm.currentPlayer!.academicProgress[widget.course.id] ?? CourseProgress.empty();
      _isUnlocked = progress.completedSubChapterIds.contains(widget.subChapter!.id);
    }

    _allowNetworkFallback = !gm.isOffline;
    _checkLocalFile();
  }

  Future<void> _checkLocalFile() async {
    try {
      final path = await AcademicService().getLocalPdfPath(fileName);
      if (mounted) {
        if (File(path).existsSync()) {
          setState(() {
            _localPdfPath = path;
            _isCheckingLocal = false;
          });
        } else {
          setState(() {
            _isCheckingLocal = false;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isCheckingLocal = false);
    }
  }


  void _showSnackBar(String message, {bool isError = false, bool isOfflineIcon = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Row(
          children: [
            Icon(
              isError ? Icons.bolt : (isOfflineIcon ? Icons.offline_pin_rounded : Icons.emoji_events), 
              color: isOfflineIcon ? Colors.greenAccent : Colors.orangeAccent, 
              size: 20
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message.toUpperCase(),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: (isError ? Colors.redAccent : Colors.blueAccent).withOpacity(0.3)),
        ),
      ),
    );
  }

  Future<void> _openPdf() async {
    final url = remotePdfUrl;
    if (url == null) {
      if (_localPdfPath != null) {
        _showSnackBar('OFFLINE MODULE IS VIEWED IN-APP');
      }
      return;
    }

    if (url.startsWith('http')) {
      final transformedUrl = AcademicService().transformPdfUrl(url);
      final uri = Uri.parse(transformedUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _showSnackBar('COULD NOT OPEN BROWSER', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gm, child) {
        final bool hasLocal = _localPdfPath != null;
        final bool showContentView = _isUnlocked && !_isCheckingLocal && (hasLocal || _allowNetworkFallback);

        return Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            title: Text(title.toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
          ),
          body: Column(
            children: [
              if (_isUnlocked) _buildHeader(gm),
              if (_isDownloading) const LinearProgressIndicator(minHeight: 2, color: Colors.redAccent, backgroundColor: Colors.white10),
              Expanded(
                child: !showContentView 
                  ? _buildSetupView(gm)
                  : _buildContentView(gm),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(GameManager gm) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: Colors.white.withOpacity(0.04),
      alignment: Alignment.center,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: Icon(Icons.picture_as_pdf, 
              size: 16, 
              color: Colors.redAccent
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              displayFileName,
              style: const TextStyle(
                color: Colors.white70, 
                fontSize: 10, 
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (!gm.isOffline && remotePdfUrl != null)
            SizedBox(
              width: 16,
              height: 16,
              child: IconButton(
                icon: const Icon(Icons.download_rounded, 
                  size: 16, 
                  color: Colors.white70
                ),
                onPressed: _openPdf,
                tooltip: 'Download to Device (Browser)',
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSetupView(GameManager gm) {
    final bool isActualLock = !_isUnlocked;
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActualLock ? Icons.lock_outline_rounded : Icons.download_for_offline_rounded, 
              size: 80, 
              color: isActualLock ? Colors.blueAccent : Colors.redAccent
            ),
            const SizedBox(height: 24),
            Text(
              (isReviewMode ? "REVIEW: ${widget.course.name}" : widget.subChapter!.title).toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
            ),
            const SizedBox(height: 12),
            Text(
              isActualLock 
                ? 'Unlock this module to access the study material and quiz.' 
                : 'This module is unlocked. Open now to read online or download for offline access.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 32),
            if (!_isDownloading)
              ElevatedButton.icon(
                onPressed: () => _handleUnlock(gm),
                icon: Icon(isActualLock ? Icons.auto_stories : Icons.chrome_reader_mode_rounded, size: 18),
                label: Text(
                  isActualLock 
                    ? "READ MODULE (-${GameBalance.energyCostPerSubChapter.toInt()}% ENERGY)" 
                    : "READ MODULE"
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isActualLock ? Colors.blueAccent : Colors.redAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            if (!isActualLock && !gm.isOffline && _localPdfPath == null)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('READY TO READ ONLINE', style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentView(GameManager gm) {
    if (_isCheckingLocal) {
      return const Center(child: CircularProgressIndicator(color: Colors.redAccent));
    }

    if (_localPdfPath != null) {
      final file = File(_localPdfPath!);
      if (file.existsSync()) {
        return SfPdfViewer.file(
          file,
          onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
            setState(() {
              _hasError = true;
              _errorMessage = details.description;
            });
          },
        );
      }
    }

    if (remotePdfUrl != null) {
      if (gm.isOffline) return _buildOfflineErrorView();

      return SfPdfViewer.network(
        AcademicService().transformPdfUrl(remotePdfUrl!), 
        onDocumentLoaded: (PdfDocumentLoadedDetails details) {
          // AUTO-CACHE: Once loaded successfully via network, download in background for future offline use
          if (_localPdfPath == null) {
            debugPrint('ModuleScreen: Auto-caching PDF for future offline access: $fileName');
            AcademicService().downloadPdf(remotePdfUrl!, fileName).then((file) {
              if (file != null && mounted) {
                setState(() => _localPdfPath = file.path);
              }
            });
          }
        },
        onDocumentLoadFailed: (PdfDocumentLoadFailedDetails details) {
          setState(() {
            _hasError = true;
            _errorMessage = details.description;
          });
        },
      );
    }

    return const Center(
      child: Text('No PDF study material available.', style: TextStyle(color: Colors.white38)),
    );
  }

  Future<void> _handleUnlock(GameManager gm) async {
    if (!_isUnlocked) {
      final cost = GameBalance.energyCostPerSubChapter;
      if (gm.currentPlayer!.energy < cost) {
        _showSnackBar('NOT ENOUGH ENERGY: ${cost.toInt()}% REQUIRED', isError: true);
        return;
      }

      setState(() => _isDownloading = true);
      final success = await gm.startSubChapter(widget.course.id, widget.subChapter!.id);
      
      if (!mounted) return;

      if (success) {
        if (!gm.isOffline && remotePdfUrl != null) {
          final file = await AcademicService().downloadPdf(remotePdfUrl!, fileName);
          if (file != null && mounted) setState(() => _localPdfPath = file.path);
        }
        if (mounted) {
          setState(() {
            _isUnlocked = true;
            _isDownloading = false;
          });
        }
        _showSnackBar('MODULE UNLOCKED (+${GameBalance.trophiesPerStudySession} TROPHIES)');
      } else {
        setState(() => _isDownloading = false);
        _showSnackBar('FAILED TO UNLOCK MODULE', isError: true);
      }
    } else {
      if (gm.isOffline && _localPdfPath == null) {
        _showSnackBar('INTERNET CONNECTION REQUIRED TO SYNC', isError: true);
        return;
      }

      if (_localPdfPath == null && !gm.isOffline) {
        if (remotePdfUrl == null) {
          _showSnackBar('REMOTE PDF URL NOT FOUND', isError: true);
          return;
        }
        setState(() => _isDownloading = true);
        final file = await AcademicService().downloadPdf(remotePdfUrl!, fileName);
        if (!mounted) return;
        setState(() {
          if (file != null) _localPdfPath = file.path;
          _isDownloading = false;
          _allowNetworkFallback = true; 
        });
        if (file != null) _showSnackBar('SYNC COMPLETE');
      } else {
        setState(() => _allowNetworkFallback = true);
      }
    }
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
            const SizedBox(height: 16),
            const Text(
              'FAILED TO LOAD MODULE',
              style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Terjadi kesalahan saat membuka file.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 12),
            ),
            const SizedBox(height: 24),
            if (_isUnlocked && remotePdfUrl != null)
              ElevatedButton.icon(
                onPressed: () async {
                  setState(() {
                    _isDownloading = true;
                    _hasError = false;
                  });
                  
                  if (_localPdfPath != null) {
                    final file = File(_localPdfPath!);
                    if (file.existsSync()) await file.delete();
                  }
                  
                  final file = await AcademicService().downloadPdf(remotePdfUrl!, fileName);
                  
                  if (mounted) {
                    setState(() {
                      if (file != null) {
                        _localPdfPath = file.path;
                        _hasError = false;
                      } else {
                        _hasError = true;
                        _errorMessage = "Download failed. Please check your internet connection.";
                      }
                      _isDownloading = false;
                    });
                  }
                  
                  if (file != null) _showSnackBar('RE-DOWNLOAD COMPLETE');
                },
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('RE-DOWNLOAD MODULE'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('GO BACK', style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOfflineErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 64, color: Colors.redAccent),
            const SizedBox(height: 24),
            const Text(
              'CONNECTION REQUIRED',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1),
            ),
            const SizedBox(height: 12),
            const Text(
              'This module has not been downloaded for offline use yet. Please connect to the internet to view it.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 12, height: 1.5),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('GO BACK'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                textStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
