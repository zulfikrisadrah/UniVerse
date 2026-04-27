import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../../../services/firestore_service.dart';
import '../../../services/game_manager.dart';
import '../../../models/player_model.dart';
import '../../../theme/app_theme.dart';

enum LeaderboardType { trophies, ipk, money }

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  LeaderboardType _selectedType = LeaderboardType.trophies;
  List<PlayerModel> _players = [];
  bool _isLoading = true;
  bool _isOffline = false;
  DateTime? _lastUpdated;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    
    final gm = Provider.of<GameManager>(context, listen: false);
    final field = _selectedType == LeaderboardType.trophies 
        ? 'trophies' 
        : (_selectedType == LeaderboardType.ipk ? 'ipkKumulatif' : 'money');
    
    LeaderboardResult result = await FirestoreService().getLeaderboard(
      limit: 10, 
      orderBy: field,
      isOffline: gm.isOffline,
    );
    
    DateTime? timestamp;
    if (result.isFromCache) {
      timestamp = await FirestoreService().getLeaderboardCacheTime(field);
    }
    
    if (mounted) {
      setState(() {
        _players = result.players;
        _isOffline = result.isFromCache;
        _lastUpdated = timestamp;
        _isLoading = false;
      });
    }
  }

  void _onTypeChanged(LeaderboardType type) {
    if (_selectedType == type) return;
    setState(() => _selectedType = type);
    _fetchData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'GLOBAL RANKINGS',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            fontSize: 16,
          ),
        ),
      ),
      body: Stack(
        children: [
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: AppTheme.ambientDecoration(Colors.indigoAccent),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 16),
                
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppTheme.glassCard,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (_isOffline)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: AppTheme.tagDecoration(Colors.orange),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.wifi_off_rounded, size: 10, color: Colors.orange),
                                    const SizedBox(width: 4),
                                    Text(
                                      'OFFLINE MODE',
                                      style: TextStyle(color: Colors.orange[300], fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildFilterRow(),
                        if (_isOffline && _lastUpdated != null) ...[
                          const SizedBox(height: 8),
                          Center(
                            child: Text(
                              'Last updated: ${_lastUpdated!.day}/${_lastUpdated!.month} ${_lastUpdated!.hour}:${_lastUpdated!.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(color: Colors.white24, fontSize: 9, fontStyle: FontStyle.italic),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(color: Colors.blueAccent),
                        )
                      : _players.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.storage_rounded, size: 48, color: Colors.white.withOpacity(0.05)),
                                  const SizedBox(height: 16),
                                  Text(
                                    _isOffline ? 'NO OFFLINE DATA FOR THIS FILTER' : 'NO PLAYER DATA DETECTED',
                                    style: const TextStyle(color: Colors.white12, letterSpacing: 2, fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                  if (_isOffline)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 8),
                                      child: Text(
                                        'Connect to internet to download global rankings.',
                                        style: TextStyle(color: Colors.white10, fontSize: 10),
                                      ),
                                    ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                              itemCount: _players.length,
                              itemBuilder: (context, index) {
                                final currentUid = FirebaseAuth.instance.currentUser?.uid;
                                final isCurrentUser = _players[index].uid == currentUid;
                                
                                return GestureDetector(
                                  onTap: () => _showPlayerDetailModal(context, _players[index], index + 1),
                                  child: _LeaderboardItem(
                                    rank: index + 1,
                                    player: _players[index],
                                    type: _selectedType,
                                    isCurrentUser: isCurrentUser,
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    Widget buildButton(String label, IconData icon, LeaderboardType type) {
      final isActive = _selectedType == type;
      final Color activeColor = _getTypeColor(type);

      return Expanded(
        child: InkWell(
          onTap: () => _onTypeChanged(type),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: AppTheme.tagDecoration(isActive ? activeColor : Colors.white).copyWith(
              color: isActive ? activeColor.withOpacity(0.1) : Colors.black.withOpacity(0.1),
              border: Border.all(
                color: isActive ? activeColor.withOpacity(0.5) : Colors.white.withOpacity(0.05),
                width: isActive ? 1.5 : 1,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: isActive ? activeColor : Colors.white24,
                ),
                const SizedBox(height: 4),
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: isActive ? activeColor : Colors.white24,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        buildButton('TROPHIES', Icons.emoji_events_outlined, LeaderboardType.trophies),
        const SizedBox(width: 8),
        buildButton('MONEY', Icons.payments_outlined, LeaderboardType.money),
        const SizedBox(width: 8),
        buildButton('GPA SCORE', Icons.school_outlined, LeaderboardType.ipk),
      ],
    );
  }

  Color _getTypeColor(LeaderboardType type) {
    switch (type) {
      case LeaderboardType.trophies: return Colors.amberAccent;
      case LeaderboardType.money: return Colors.greenAccent;
      case LeaderboardType.ipk: return Colors.indigoAccent;
    }
  }

  void _showPlayerDetailModal(BuildContext context, PlayerModel player, int rank) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _PlayerDetailSheet(player: player, rank: rank),
    );
  }
}

class _LeaderboardItem extends StatelessWidget {
  final int rank;
  final PlayerModel player;
  final LeaderboardType type;
  final bool isCurrentUser;

  const _LeaderboardItem({
    required this.rank,
    required this.player,
    required this.type,
    this.isCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    final username = player.username;
    final Color mainColor = _getTypeColor(type);
    final bool isCurrentPlayer = isCurrentUser;
    final bool isTop3 = rank <= 3;
    
    Color rankColor = Colors.white24;
    String status = 'Top Tier';
    
    if (rank == 1) {
      rankColor = Colors.amber;
      status = 'Champion';
    } else if (rank == 2) {
      rankColor = const Color(0xFFC0C0C0);
      status = 'Elite';
    } else if (rank == 3) {
      rankColor = const Color(0xFFCD7F32);
      status = 'Legend';
    }
    
    String valueText;
    IconData icon;

    switch (type) {
      case LeaderboardType.ipk:
        valueText = player.ipkKumulatif.toStringAsFixed(2);
        icon = Icons.school;
        break;
      case LeaderboardType.money:
        valueText = player.formattedMoney;
        icon = Icons.payments;
        break;
      default:
        valueText = player.trophies.toString();
        icon = Icons.emoji_events;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: (isCurrentPlayer ? AppTheme.glassCardDeep : AppTheme.glassCard).copyWith(
        color: isCurrentPlayer ? Colors.blueAccent.withOpacity(0.12) : null,
        border: Border.all(
          color: isCurrentPlayer 
              ? Colors.blueAccent.withOpacity(0.6)
              : (isTop3 ? rankColor.withOpacity(0.3) : Colors.white.withOpacity(0.08)),
          width: isCurrentPlayer ? 1.5 : 1,
        ),
        boxShadow: isCurrentPlayer 
            ? [BoxShadow(color: Colors.blueAccent.withOpacity(0.15), blurRadius: 10, spreadRadius: 0)] 
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: AppTheme.circleIconDecoration(isTop3 ? rankColor : Colors.black).copyWith(
                color: isTop3 ? rankColor : Colors.black.withOpacity(0.3),
                border: Border.all(
                  color: isCurrentPlayer ? Colors.blueAccent.withOpacity(0.5) : Colors.white10,
                  width: 1,
                ),
              ),
              child: Text(
                '$rank',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: isTop3 ? const Color(0xFF0F172A) : (isCurrentPlayer ? Colors.blueAccent : Colors.white38),
                ),
              ),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    username,
                    style: TextStyle(
                      color: isCurrentPlayer ? Colors.blueAccent : Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (isTop3)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: rankColor.withOpacity(0.8),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: AppTheme.tagDecoration(mainColor),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 14, color: mainColor),
                  const SizedBox(width: 6),
                  Text(
                    valueText,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: mainColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getTypeColor(LeaderboardType type) {
    switch (type) {
      case LeaderboardType.trophies: return Colors.amberAccent;
      case LeaderboardType.money: return Colors.greenAccent;
      case LeaderboardType.ipk: return Colors.indigoAccent;
    }
  }
}

class _PlayerDetailSheet extends StatelessWidget {
  final PlayerModel player;
  final int rank;

  const _PlayerDetailSheet({required this.player, required this.rank});

  @override
  Widget build(BuildContext context) {
    const Color accentColor = Colors.blueAccent;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      decoration: AppTheme.glassCardDeep.copyWith(
        border: Border.all(color: accentColor.withOpacity(0.2), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: AppTheme.circleIconDecoration(accentColor).copyWith(
                    color: Colors.black.withOpacity(0.3),
                  ),
                  child: const Icon(
                    Icons.account_circle,
                    size: 32,
                    color: Colors.white38,
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        player.username,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: AppTheme.tagDecoration(Colors.orangeAccent),
                        child: Text(
                          'SEMESTER ${player.semesterNumber}'.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.orangeAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white24, size: 24),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
                decoration: AppTheme.glassCard.copyWith(
                  color: Colors.black.withOpacity(0.2),
                ),
              child: Column(
                children: [
                  Row(
                    children: [
                      _buildStatTile('TROPHIES', '${player.trophies}', Icons.emoji_events, Colors.amberAccent),
                      const SizedBox(width: 12),
                      _buildStatTile('BALANCE', player.formattedMoney, Icons.account_balance_wallet, Colors.greenAccent),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildStatTile('GPA SCORE', '${player.ipkKumulatif.toStringAsFixed(2)}/4.00', Icons.school, Colors.indigoAccent),
                      const SizedBox(width: 12),
                      _buildStatTile('TOTAL SKS', '${player.totalSks}', Icons.menu_book, Colors.cyanAccent),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatTile(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: AppTheme.tagDecoration(color),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(color: color.withOpacity(0.6), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

