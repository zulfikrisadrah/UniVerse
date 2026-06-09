import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/game_manager.dart';
import '../../../models/player_model.dart';
import '../../../models/game_constants.dart';
import '../../../theme/app_theme.dart';

class CanteenScreen extends StatelessWidget {
  const CanteenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameManager>(
      builder: (context, gameManager, child) {
        final player = gameManager.currentPlayer;

        if (player == null) {
          return const Scaffold(
            backgroundColor: Color(0xFF0F172A),
            body: Center(
                child: CircularProgressIndicator(color: Colors.blueAccent)),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor: Colors.white,
            centerTitle: true,
            title: const Text(
              'CANTEEN',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 2.5,
                fontSize: 16,
              ),
            ),
          ),
          body: Stack(
            children: [
              Positioned(
                top: -50,
                right: -50,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: AppTheme.ambientDecoration(Colors.greenAccent),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          _buildHUDStat(
                              'ENERGY',
                              '${player.energy.toStringAsFixed(0)}%',
                              Colors.redAccent,
                              Icons.bolt),
                          const SizedBox(width: 20),
                          _buildHUDStat('MONEY', player.formattedMoney,
                              Colors.greenAccent, Icons.account_balance_wallet),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        children: [
                          Icon(Icons.restaurant_menu,
                              size: 12, color: Colors.white38),
                          SizedBox(width: 8),
                          Text(
                            'MENU',
                            style: TextStyle(
                                color: Colors.white38,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        itemCount: canteenFoods.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.3,
                        ),
                        itemBuilder: (context, index) {
                          final food = canteenFoods[index];
                          final isBuffActiveForFood =
                              food.rewardBonus != null &&
                                  player.isRewardBonusActive;
                          final canBuy = player.money >= food.price &&
                              !isBuffActiveForFood;

                          return _buildFoodItem(
                            context,
                            gameManager,
                            food,
                            canBuy: canBuy,
                            isBuffConflict: isBuffActiveForFood,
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
      },
    );
  }

  Widget _buildHUDStat(String label, String value, Color color, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: TextStyle(
              color: color.withOpacity(0.5),
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFoodItem(
    BuildContext context,
    GameManager gameManager,
    FoodData food, {
    required bool canBuy,
    required bool isBuffConflict,
  }) {
    final bool isAffordable = gameManager.currentPlayer!.money >= food.price;
    final bool isDisabled = !isAffordable || isBuffConflict;

    return InkWell(
      onTap: isDisabled
          ? () => _handleDisabledTap(context, isAffordable, isBuffConflict)
          : () => _buyFood(context, gameManager, food),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: AppTheme.glassCard,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: AppTheme.circleIconDecoration(Colors.black),
                  child: Icon(
                    _getFoodIcon(food.id),
                    size: 18,
                    color: !isDisabled ? Colors.greenAccent : Colors.white24,
                  ),
                ),
                Text(
                  PlayerModel.formatCurrency(food.price),
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    color: isAffordable
                        ? Colors.greenAccent
                        : Colors.redAccent.withOpacity(0.5),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.name,
                  style: TextStyle(
                    color: !isDisabled ? Colors.white : Colors.white24,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    _buildHUDTag('+${food.energyRestore.toInt()}% ENERGY',
                        Colors.redAccent),
                    if (food.rewardBonus != null)
                      _buildHUDTag(
                          '+${(food.rewardBonus! * 100).toInt()}% REWARD',
                          isBuffConflict
                              ? Colors.white24
                              : Colors.orangeAccent),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _handleDisabledTap(
      BuildContext context, bool isAffordable, bool isBuffConflict) {
    if (isBuffConflict) {
      _showHUDError(context, 'A BUFF IS ALREADY ACTIVE!');
    } else if (!isAffordable) {
      _showHUDError(context, 'NOT ENOUGH MONEY!');
    }
  }

  Widget _buildHUDTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: AppTheme.tagDecoration(color),
      child: Text(
        text,
        style:
            TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: color),
      ),
    );
  }

  IconData _getFoodIcon(String id) {
    switch (id) {
      case 'nasi_murah':
        return Icons.rice_bowl;
      case 'nasi_lauk':
        return Icons.lunch_dining;
      case 'nasi_komplit':
        return Icons.dinner_dining;
      case 'kopi':
        return Icons.coffee;
      case 'snack':
        return Icons.fastfood;
      case 'nasi_spesial':
        return Icons.star;
      default:
        return Icons.restaurant;
    }
  }

  void _buyFood(
      BuildContext context, GameManager gameManager, FoodData food) async {
    final player = gameManager.currentPlayer!;

    if (player.money < food.price) {
      _showHUDError(context, 'NOT ENOUGH MONEY!');
      return;
    }

    if (food.rewardBonus != null && player.isRewardBonusActive) {
      _showHUDError(context, 'A BUFF IS ALREADY ACTIVE!');
      return;
    }

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      pageBuilder: (context, _, __) => Container(),
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (context, a1, a2, child) {
        return Transform.scale(
          scale: a1.value,
          child: Opacity(
            opacity: a1.value,
            child: AlertDialog(
              title: Text(
                '${food.name.toUpperCase()}',
                textAlign: TextAlign.center,
              ),
              contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(color: Colors.white12, height: 1),
                  const SizedBox(height: 12),
                  _buildDialogStat(
                      'Price',
                      PlayerModel.formatCurrency(food.price),
                      Colors.blueAccent),
                  _buildDialogStat('Energy Recovery',
                      '+${food.energyRestore.toInt()}%', Colors.greenAccent),
                  if (food.rewardBonus != null)
                    _buildDialogStat(
                        'Reward Bonus',
                        '+${(food.rewardBonus! * 100).toInt()}%',
                        Colors.orangeAccent),
                ],
              ),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: AppTheme.dangerButtonStyle,
                  child: const Text('CANCEL'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    final success = await gameManager.buyFood(food);
                    if (!success && context.mounted) {
                      if (food.rewardBonus != null &&
                          player.isRewardBonusActive) {
                        _showHUDError(context, 'A BUFF IS ALREADY ACTIVE!');
                      } else if (player.money < food.price) {
                        _showHUDError(context, 'NOT ENOUGH MONEY!');
                      }
                    }
                  },
                  style: AppTheme.primaryButtonStyle,
                  child: const Text('PURCHASE'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDialogStat(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label.toUpperCase(),
              style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  void _showHUDError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message.toUpperCase(),
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 1),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.redAccent.withOpacity(0.3)),
        ),
      ),
    );
  }
}
