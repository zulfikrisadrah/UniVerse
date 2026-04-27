import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart';
import '../../services/game_manager.dart';

class TriviaQuestion {
  final String category;
  final String question;
  final String correctAnswer;
  final List<String> incorrectAnswers;
  final List<String> allAnswers;
  
  TriviaQuestion({
    required this.category,
    required this.question,
    required this.correctAnswer,
    required this.incorrectAnswers,
  }) : allAnswers = _shuffleAnswers(correctAnswer, incorrectAnswers);
  
  static List<String> _shuffleAnswers(String correct, List<String> incorrect) {
    final answers = [...incorrect, correct];
    answers.shuffle();
    return answers;
  }
  
  Map<String, dynamic> toJson() => {
    'category': category,
    'question': question,
    'correctAnswer': correctAnswer,
    'incorrectAnswers': incorrectAnswers,
  };
  
  factory TriviaQuestion.fromJson(Map<String, dynamic> json) {
    return TriviaQuestion(
      category: json['category'],
      question: json['question'],
      correctAnswer: json['correctAnswer'],
      incorrectAnswers: List<String>.from(json['incorrectAnswers']),
    );
  }
  
  bool isCorrect(String answer) => answer == correctAnswer;
}

enum TriviaCategory {
  android('android', 'Android', '🤖'),
  angular('angular', 'Angular', '🅰️'),
  arcGIS('arc-gis', 'ArcGIS', '🗺️'),
  aws('aws', 'AWS', '☁️'),
  bash('bash', 'Bash', '⌨️'),
  c('c-(programming-language)', 'C Language', '©️'),
  cSharp('c-sharp', 'C#', '#️⃣'),
  cPlusPlus('c%2B%2B', 'C++', '➕'),
  css('css', 'CSS', '🎨'),
  cybersecurity('cybersecurity', 'Cybersecurity', '🔒'),
  django('django', 'Django', '🐍'),
  dotnetFramework('dotnet-framework', '.NET Framework', '💠'),
  eclipse('eclipse', 'Eclipse', '🌘'),
  frontEnd('front-end-development', 'Front-End', '🖥️'),
  git('git', 'Git', '🌿'),
  go('go', 'Go', '🐹'),
  googleCloudPlatform('google-cloud-platform', 'GCP', '☁️'),
  hadoop('hadoop', 'Hadoop', '🐘'),
  html('html', 'HTML', '🌐'),
  itOperations('it-operations', 'IT Operations', '⚙️'),
  java('java', 'Java', '☕'),
  javascript('javascript', 'JavaScript', '📜'),
  jquery('jquery', 'jQuery', '💧'),
  json('json', 'JSON', '📦'),
  kotlin('kotlin', 'Kotlin', '🎯'),
  linux('linux', 'Linux', '🐧'),
  machineLearning('machine-learning', 'Machine Learning', '🧠'),
  matlab('matlab', 'MATLAB', '📉'),
  mongodb('mongodb', 'MongoDB', '🍃'),
  mysql('mysql', 'MySQL', '🐬'),
  nodejs('node.js', 'Node.js', '�'),
  nosql('nosql', 'NoSQL', '💾'),
  objectiveC('objective-c', 'Objective-C', '🍎'),
  oop('object-oriented-programming', 'OOP', '🧩'),
  php('php', 'PHP', '🐘'),
  python('python', 'Python', '🐍'),
  r('r', 'R Language', '📊'),
  reactJs('reactjs', 'ReactJS', '⚛️'),
  restApi('rest-api', 'REST API', '🔌'),
  rubyOnRails('ruby-on-rails', 'Ruby on Rails', '�'),
  rust('rust', 'Rust', '🦀'),
  scala('scala', 'Scala', '💎'),
  springFramework('spring-framework', 'Spring Framework', '🍃'),
  swift('swift', 'Swift', '🐦'),
  tsql('t-sql', 'T-SQL', '�️'),
  unity('unity', 'Unity', '🎮'),
  xml('xml', 'XML', '�');
  
  final String slug;
  final String displayName;
  final String emoji;
  
  const TriviaCategory(this.slug, this.displayName, this.emoji);
}

class TriviaService {
  static const String _baseUrlProp = 'https://raw.githubusercontent.com/Ebazhanov/linkedin-skill-assessments-quizzes/refs/heads/main';
  
  // ============================================================================
  // FITUR: TRIVIA FETCHING (GitHub Hybrid Source)
  // Mengelola pengambilan soal dari GitHub dengan sistem caching dan anti-repeat.
  // Methods:
  //   - fetchQuestions()  : Hybrid fetch (Hive -> GitHub) + Anti-Repeat filtering
  //   - _fetchFromGitHub(): HTTP GET raw markdown dari repository Ebazhanov
  //   - _parseMarkdown()  : Engine parser markdown menggunakan Regex
  //   - fetchQuickGame()  : Shortcut untuk mengambil 5 soal arcade
  //   - isCategoryCached(): Cek ketersediaan soal di Hive (untuk offline status)
  // ============================================================================
  static Future<List<TriviaQuestion>> fetchQuestions({
    required TriviaCategory category,
    int amount = 5,
  }) async {
    final box = Hive.box('trivia_cache');
    final cacheKey = 'quiz_v12_${category.slug}';
    
    List<TriviaQuestion> allQuestions = [];
    
    if (box.containsKey(cacheKey)) {
      debugPrint('TriviaService: Loading ${category.displayName} from Hive Cache');
      final cachedList = box.get(cacheKey) as List;
      allQuestions = cachedList.map((e) => TriviaQuestion.fromJson(Map<String, dynamic>.from(e))).toList();
    }
    
    if (allQuestions.isEmpty) {
      debugPrint('TriviaService: Fetching ${category.displayName} from GitHub...');
      try {
        final rawQuestions = await _fetchFromGitHub(category);
        if (rawQuestions.isNotEmpty) {
          allQuestions = rawQuestions;
          final jsonList = allQuestions.map((q) => q.toJson()).toList();
          await box.put(cacheKey, jsonList);
          debugPrint('TriviaService: Saved ${allQuestions.length} questions to Cache');
        }
      } catch (e) {
        debugPrint('TriviaService: Error fetching from GitHub: $e');
        if (allQuestions.isEmpty) rethrow;
      }
    }
    
    if (allQuestions.isEmpty) {
      throw Exception('No question availble for ${category.displayName}');
    }
    
    final player = GameManager.instance.currentPlayer;
    if (player != null) {
      final answeredIds = player.answeredTriviaIds[category.slug] ?? [];
      
      List<TriviaQuestion> availablePool = allQuestions.where((q) {
        final qId = _generateId(q.question);
        return !answeredIds.contains(qId);
      }).toList();
      
      debugPrint('TriviaService: ${availablePool.length} questions available after anti-repeat filtering.');
      
      if (availablePool.length < amount) {
        debugPrint('TriviaService: Pool exhausted for ${category.displayName}. Resetting answered IDs.');
        player.answeredTriviaIds[category.slug] = [];
        availablePool = allQuestions;
      }
      
      allQuestions = availablePool;
    }
    
    allQuestions.shuffle();
    return allQuestions.take(amount).toList();
  }

  // ============================================================================
  // FITUR: TRIVIA BACKGROUND SYNC (Offline Readiness)
  // Melakukan download soal di background saat aplikasi pertama kali dibuka (online).
  // Methods:
  //   - precacheCategories(): Proactive caching untuk semua kategori yang aktif
  // ============================================================================
  static Future<void> precacheCategories(List<String> categorySlugs) async {
    debugPrint('TriviaService: Starting background pre-cache for ${categorySlugs.length} categories...');
    
    for (var slug in categorySlugs) {
      try {
        final category = TriviaCategory.values.firstWhere((c) => c.slug == slug);
        if (!isCategoryCached(category)) {
          debugPrint('TriviaService: Pre-fetching ${category.displayName}...');
          await fetchQuestions(category: category, amount: 1);
        }
      } catch (e) {
        debugPrint('TriviaService: Failed to pre-cache category $slug: $e');
      }
    }
    debugPrint('TriviaService: Background pre-cache complete.');
  }

  static bool isCategoryCached(TriviaCategory category) {
    try {
      final box = Hive.box('trivia_cache');
      final cacheKey = 'quiz_v12_${category.slug}';
      if (box.containsKey(cacheKey)) {
        final cachedList = box.get(cacheKey);
        return cachedList != null && (cachedList as List).isNotEmpty;
      }
    } catch (e) {
      debugPrint('TriviaService: Error checking cache: $e');
    }
    return false;
  }

  static String _generateId(String text) {
    return text.length.toString() + text.substring(0, text.length > 20 ? 20 : text.length).hashCode.toString();
  }
  
  static Future<List<TriviaQuestion>> _fetchFromGitHub(TriviaCategory category) async {
    final url = '$_baseUrlProp/${category.slug}/${category.slug}-quiz.md';
    
    final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
    
    if (response.statusCode == 200) {
      return _parseMarkdown(response.body, category.displayName);
    } else {
      throw Exception('HTTP ${response.statusCode}: Failed to fetch questions from GitHub');
    }
  }
  
  static List<TriviaQuestion> _parseMarkdown(String markdown, String categoryName) {
    debugPrint('TriviaService: Parsing Markdown for $categoryName...');
    final lines = LineSplitter.split(markdown).toList();
    final List<TriviaQuestion> questions = [];
    
    String? currentQuestion;
    String? currentCorrect;
    List<String> currentIncorrect = [];
    
    bool inQuestion = false;
    bool inOption = false;
    bool isCorrectOption = false;
    String accumulator = "";

    void finishSegment() {
      if (accumulator.isEmpty) return;
      var text = accumulator.trim();
      accumulator = "";

      if (inQuestion) {
        currentQuestion = text;
      } else if (inOption) {
        text = text
            .replaceAll(RegExp(r'```[a-zA-Z]*'), '')
            .replaceAll('```', '')
            .replaceAll('`', '')
            .replaceAll(RegExp(r'\[reference\].*$', caseSensitive: false), '')
            .replaceAll(RegExp(r'\[source\].*$', caseSensitive: false), '')
            .trim();
        
        if (isCorrectOption) {
          currentCorrect = text;
        } else {
          currentIncorrect.add(text);
        }
      }
    }

    void addQuestion() {
      finishSegment();
      if (currentQuestion != null && currentCorrect != null && currentIncorrect.isNotEmpty) {
        final qText = currentQuestion!;
        final options = [currentCorrect!, ...currentIncorrect];
        
        bool hasImage = qText.contains('![') || qText.contains('[img]') || options.any((opt) => opt.contains('![') || opt.contains('[img]'));
        
        if (!hasImage) {
          questions.add(TriviaQuestion(
            category: categoryName,
            question: qText,
            correctAnswer: currentCorrect!,
            incorrectAnswers: List.from(currentIncorrect),
          ));
        }
      }
      
      currentQuestion = null;
      currentCorrect = null;
      currentIncorrect = [];
      inQuestion = false;
      inOption = false;
    }

    for (var line in lines) {
      final trimmedLine = line.trim();
      
      if (trimmedLine.startsWith('#### Q')) {
        addQuestion();
        inQuestion = true;
        inOption = false;
        accumulator = trimmedLine.replaceFirst(RegExp(r'^####\s*Q\d*\.?\s*'), '').trim();
        continue;
      }

      final correctMatch = RegExp(r'^[-+*]\s*\[x\]', caseSensitive: false).matchAsPrefix(trimmedLine);
      final incorrectMatch = RegExp(r'^[-+*]\s*\[ \]', caseSensitive: false).matchAsPrefix(trimmedLine);

      if (correctMatch != null || incorrectMatch != null) {
        finishSegment();
        inQuestion = false;
        inOption = true;
        isCorrectOption = correctMatch != null;
        
        accumulator = trimmedLine.replaceFirst(RegExp(r'^[-+*]\s*\[[ x]\]', caseSensitive: false), '').trim();
        
        if (RegExp(r'^[A-D]\.?$').hasMatch(accumulator)) {
          accumulator = ""; 
        }
        continue;
      }

      final isMarkdownLink = RegExp(r'^(\d+\.\s*)?\[.*\][\s:]*\(?http', caseSensitive: false).hasMatch(trimmedLine);
      final normalizedLine = trimmedLine.replaceAll(RegExp(r'^[\s*_\[\]#\d.]+'), '').toLowerCase();
      
      if (isMarkdownLink || 
          normalizedLine.startsWith('explanation') || 
          normalizedLine.startsWith('detailed') ||
          normalizedLine.startsWith('note') ||
          normalizedLine.startsWith('official') ||
          normalizedLine.startsWith('source') ||
          normalizedLine.startsWith('reference') ||
          normalizedLine.startsWith('technically,') ||
          normalizedLine.startsWith('formation,') ||
          normalizedLine.startsWith('blog.logrocket')) {
        finishSegment();
        inQuestion = false;
        inOption = false;
        continue;
      }

      if (inQuestion || inOption) {
        if (accumulator.isNotEmpty) accumulator += "\n";
        accumulator += line;
      }
    }
    
    addQuestion();

    debugPrint('TriviaService: Parsed ${questions.length} questions (Filtered out image-based ones).');
    return questions;
  }
  
  static Future<List<TriviaQuestion>> fetchQuickGame({
    required TriviaCategory category,
  }) {
    return fetchQuestions(category: category, amount: 5);
  }
}
