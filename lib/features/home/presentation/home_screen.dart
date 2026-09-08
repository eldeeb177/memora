import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/core/config/game_config.dart';
import 'package:test_app/core/services/audio_service.dart';
import 'package:test_app/core/services/persistence_service.dart';
import 'package:test_app/features/game/domain/game_entities.dart';
import 'package:test_app/features/game/presentation/game_notifier.dart';
import 'package:test_app/features/game/presentation/game_screen.dart';
import 'package:test_app/features/home/presentation/level_selection_screen.dart';
import 'package:test_app/features/shop/presentation/theme_shop_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const List<String> _slotOptions = [
    'Random', '4', '5', '6', '7', '8', '9', '10', '11', '12',
  ];

   late Difficulty _difficulty;
  late int _slotIndex;

  @override
  void initState() {
    super.initState();
    final persistence = ref.read(persistenceServiceProvider);
    _difficulty = persistence.lastSelectedDifficulty;
    _slotIndex = persistence.easySlotsIndex;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(audioServiceProvider).startMusic();
    });
  }

  void _toggleDifficulty() {
    ref.read(audioServiceProvider).playTap();
    setState(() {
      _difficulty = switch (_difficulty) {
        Difficulty.easy => Difficulty.medium,
        Difficulty.medium => Difficulty.hard,
        Difficulty.hard => Difficulty.easy,
      };
    });
    ref.read(persistenceServiceProvider).setLastSelectedDifficulty(_difficulty);
  }

  void _incrementSlots() {
    ref.read(audioServiceProvider).playTap();
    setState(() {
      _slotIndex = (_slotIndex + 1) % _slotOptions.length;
    });
    ref.read(persistenceServiceProvider).setEasySlotsIndex(_slotIndex);
  }

  void _startGame() {
    ref.read(audioServiceProvider).playTap();

    int slots = 4;
    if (_difficulty == Difficulty.easy) {
      final option = _slotOptions[_slotIndex];
      slots = option == 'Random' ? (4 + Random().nextInt(9)) : int.parse(option);
    }

    ref.read(gameProvider.notifier).startGame(_difficulty, slots);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const GameScreen()));
  }

  void _openLevelSelection() {
    ref.read(audioServiceProvider).playTap();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LevelSelectionScreen()),
    );
  }

void _openThemeShop() {
    ref.read(audioServiceProvider).playTap();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ThemeShopScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEasy = _difficulty == Difficulty.easy;
    final difficultyText = _difficulty.name.toUpperCase();
    final slotsText = _slotOptions[_slotIndex];
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: Image.asset(GameConfig.startBackground, fit: BoxFit.cover)),
          Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // اللوجو أعلى زر Start
                  Image.asset(
                    GameConfig.logo,
                    width: 360,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 30),
                  // زر بدء اللعبة
                  GestureDetector(
                    onTap: _startGame,
                    child: Image.asset(GameConfig.getIconAsset('start.png'), width: 160),
                  ),
                  const SizedBox(height: 16),
                  // اختيار الصعوبة وعدد العناصر
                  SizedBox(
                    width: screenWidth,
                    height: 60,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        GestureDetector(
                          onTap: _toggleDifficulty,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Image.asset(GameConfig.getIconAsset('empty_btn.png'), width: 140),
                              Text(
                                difficultyText,
                                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        if (isEasy)
                          Positioned(
                            left: (screenWidth / 2) + 80,
                            child: GestureDetector(
                              onTap: _incrementSlots,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Image.asset(GameConfig.getIconAsset('count_btn.png'), width: 50),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 2.0),
                                    child: Text(
                                      slotsText,
                                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // زر اختيار المستوى أسفل زر الصعوبة
                  GestureDetector(
                    onTap: _openLevelSelection,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.asset(GameConfig.getIconAsset('empty_btn.png'), width: 140),
                        const Text(
                          'LEVELS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                   const SizedBox(height: 12),
                  // زر متجر الثيمات
                  GestureDetector(
                    onTap: _openThemeShop,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.asset(GameConfig.getIconAsset('empty_btn.png'), width: 140),
                        const Text(
                          'THEMES',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 60),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}