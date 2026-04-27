import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/game_manager.dart';
import '../../../services/trivia_service.dart';
import '../../../theme/app_theme.dart';

class TriviaSettingsScreen extends StatefulWidget {
  const TriviaSettingsScreen({super.key});

  @override
  State<TriviaSettingsScreen> createState() => _TriviaSettingsScreenState();
}

class _TriviaSettingsScreenState extends State<TriviaSettingsScreen> {
  late List<String> _enabledCategories;
  late List<TriviaCategory> _allCategories;
  List<TriviaCategory> _filteredCategories = [];
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  @override
  void initState() {
    super.initState();
    final gameManager = Provider.of<GameManager>(context, listen: false);
    _enabledCategories = List.from(gameManager.currentPlayer?.enabledTriviaCategories ?? []);
    
    _allCategories = List.from(TriviaCategory.values);
    _allCategories.sort((a, b) => a.displayName.compareTo(b.displayName));
    _filteredCategories = _allCategories;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
      _filteredCategories = _allCategories.where((category) {
        return category.displayName.toLowerCase().contains(_searchQuery);
      }).toList();
    });
  }

  void _toggleCategory(String slug) {
    setState(() {
      if (_enabledCategories.contains(slug)) {
        if (_enabledCategories.length > 1) {
          _enabledCategories.remove(slug);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent, size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'YOU MUST SELECT AT LEAST ONE CATEGORY.',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1),
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFF1E293B),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.orangeAccent.withOpacity(0.3)),
              ),
            ),
          );
        }
      } else {
        _enabledCategories.add(slug);
      }
    });
  }

  Future<void> _saveSettings() async {
    final gameManager = Provider.of<GameManager>(context, listen: false);
    await gameManager.updateTriviaCategories(_enabledCategories);
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          'TRIVIA SETTINGS',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 16),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Search Categories...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1),
                prefixIcon: Icon(Icons.search, color: Colors.blueAccent.withOpacity(0.5), size: 18),
                suffixIcon: _searchQuery.isNotEmpty 
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 16, color: Colors.white38),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged("");
                      },
                    )
                  : null,
                filled: true,
                fillColor: const Color(0xFF1E293B),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.05)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.05)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.blueAccent, width: 1),
                ),
              ),
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.softTagDecoration(Colors.blueAccent).copyWith(
                color: Colors.blueAccent.withOpacity(0.05),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blueAccent, size: 18),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Select mission types you want to appear in the arcade center.',
                      style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          Expanded(
            child: _filteredCategories.isEmpty 
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off, size: 48, color: Colors.white.withOpacity(0.1)),
                      const SizedBox(height: 16),
                      Text(
                        'No categories found.',
                        style: TextStyle(color: Colors.white.withOpacity(0.2), fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 12),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                  itemCount: _filteredCategories.length,
                  itemBuilder: (context, index) {
                    final category = _filteredCategories[index];
                    final isEnabled = _enabledCategories.contains(category.slug);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () => _toggleCategory(category.slug),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                          decoration: AppTheme.glassCard.copyWith(
                            color: isEnabled ? Colors.blueAccent.withOpacity(0.1) : const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isEnabled ? Colors.blueAccent : Colors.white.withOpacity(0.05),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(category.emoji, style: const TextStyle(fontSize: 24)),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      category.displayName.toUpperCase(),
                                      style: TextStyle(
                                        color: isEnabled ? Colors.white : Colors.white38,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Checkbox(
                                value: isEnabled,
                                onChanged: (_) => _toggleCategory(category.slug),
                                activeColor: Colors.blueAccent,
                                checkColor: const Color(0xFF0F172A),
                                side: BorderSide(color: Colors.white.withOpacity(0.2)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _saveSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: const Color(0xFF0F172A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('APPLY SETTINGS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 2)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
