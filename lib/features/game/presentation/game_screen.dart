import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/core/services/audio_service.dart';
import 'package:test_app/core/services/google_ad.dart';
import 'package:test_app/core/services/persistence_service.dart';
import 'package:test_app/features/game/domain/lottie_overlay.dart';
import 'package:test_app/features/game/domain/star_calculator.dart';
import 'package:test_app/features/home/presentation/home_screen.dart';
import 'package:test_app/features/settings/presentation/setting_dialog.dart';
import '../../../core/config/game_config.dart';
import '../../shop/domain/item_theme_model.dart';
import '../../shop/presentation/selected_theme_notifier.dart';
import 'game_notifier.dart';
import 'can_widget.dart';
import '../domain/game_entities.dart';
import 'win_dialog.dart';

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  static const _secretRevealDuration = Duration(seconds: 3);
  static const _winDialogDelay = Duration(milliseconds: 50);

  bool _showSecretSequence = true;
  Timer? _hideTimer;

  bool _isWinDialogScheduledOrShowing = false;

  @override
  void initState() {
    super.initState();
    _startHideTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(audioServiceProvider).startMusic();
    });
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_secretRevealDuration, () {
      if (mounted) setState(() => _showSecretSequence = false);
    });
  }

  void _useUndo() {
    final persistence = ref.read(persistenceServiceProvider);
    final currentUndoCount = persistence.undoCount;

    if (currentUndoCount > 0) {
      final didUndo = ref.read(gameProvider.notifier).undoLastMove();
      if (didUndo) {
        persistence.setUndoCount(currentUndoCount - 1);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No moves to undo!'),
            duration: Duration(seconds: 1),
          ),
        );
      }
    } else {
      final adService = ref.read(adServiceProvider);
      adService.showRewardedAd(
        onRewardEarned: () {
          if (mounted) {
            ref.read(persistenceServiceProvider).setUndoCount(10);
          }
        },
        onAdNotReady: () {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ad is still loading, try again in a moment'),
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
      );
    }
  }

  void _useHint() {
    final persistence = ref.read(persistenceServiceProvider);
    final currentHints = persistence.hintsCount;

    if (currentHints > 0) {
      persistence.setHintsCount(currentHints - 1);
      setState(() => _showSecretSequence = true);
      _startHideTimer();
    } else {
      final adService = ref.read(adServiceProvider);
      adService.showRewardedAd(
        onRewardEarned: () {
          if (mounted) {
            ref.read(persistenceServiceProvider).setHintsCount(currentHints + 5);
          }
        },
        onAdNotReady: () {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ad is still loading, try again in a moment'),
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
      );
    }
  }

  void _onLevelChanged() {
    setState(() {
      _showSecretSequence = true;
      _isWinDialogScheduledOrShowing = false;
    });
    _startHideTimer();
  }

  void _maybeScheduleWinDialog(GameState next) {
    if (!next.isLevelComplete || _isWinDialogScheduledOrShowing) return;

    _isWinDialogScheduledOrShowing = true;

    Future.delayed(_winDialogDelay, () {
      if (mounted) _showWinDialog(context, next);
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<GameState>(gameProvider, (previous, next) {
      final isNewLevel =
          previous?.currentLevel.levelNumber != next.currentLevel.levelNumber;
      if (isNewLevel) _onLevelChanged();
      _maybeScheduleWinDialog(next);
    });

    final gameState = ref.watch(gameProvider);
    final gameNotifier = ref.read(gameProvider.notifier);
    final selectedTheme = ref.watch(selectedThemeProvider);
    final persistence = ref.watch(persistenceServiceProvider);

    final String backgroundImage = selectedTheme.bgPath;
    final rows = _splitIntoRows(gameState.playerRow);

    return PopScope(
      canPop: false, // منع الخروج الافتراضي عبر pop
    onPopInvokedWithResult: (didPop, result) {
      if (didPop) return;
      
      // تشغيل صوت الضغطة
      ref.read(audioServiceProvider).playTap();

      // العودة مباشرة للشاشة الرئيسية وتصفير الـ Stack
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    },

      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(backgroundImage, fit: BoxFit.cover, alignment: Alignment.topCenter),
            ),
            SafeArea(
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: _buildTopBar(context, gameState, selectedTheme, persistence.hintsCount, persistence.undoCount),
                  ),
                  Align(
                    alignment: Alignment.center,
                    child: _buildCansGrid(rows, gameState, gameNotifier),
                  ),
                  Positioned(
                    bottom: 120,
                    left: 0,
                    right: 0,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 250),
                      opacity: _showSecretSequence ? 1.0 : 0.0,
                      child: _buildReferenceRow(gameState.currentLevel.secretSequence),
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

  List<List<Can>> _splitIntoRows(List<Can> playerRow) {
    if (playerRow.length <= 6) return [playerRow];
    final mid = (playerRow.length / 2).ceil();
    return [playerRow.sublist(0, mid), playerRow.sublist(mid)];
  }

  static String formatTime(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Widget _buildTopBar(
    BuildContext context,
    GameState gameState,
    ItemThemeModel selectedTheme,
    int hintsCount,
    int undoCount,
  ) {
    final showTimer = gameState.difficulty == Difficulty.hard;

    return Column(
      children: [
        Container(
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  GestureDetector(
        onTap: () {
      ref.read(audioServiceProvider).playTap();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    },
    child: Image.asset(GameConfig.getIconAsset('home1.png'), width: 40, height: 40),
  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => showDialog(
                      context: context,
                      barrierDismissible: true,
                      builder: (context) => const SettingsDialog(),
                    ),
                    child: Image.asset(GameConfig.getIconAsset('settings.png'), width: 40, height: 40),
                  ),
                  const SizedBox(width: 6),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(GameConfig.getIconAsset('lvl.png'), width: 100, height: 40),
                      Text(
                        gameState.difficulty == Difficulty.easy
                            ? 'Free Play'
                            : 'Level ${gameState.currentLevel.levelNumber}',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  if (showTimer) ...[
                    const SizedBox(width: 6),
                    Text(
                      formatTime(gameState.elapsedSeconds),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        shadows: [Shadow(blurRadius: 6, color: Colors.black)],
                      ),
                    ),
                  ],
                ],
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: _useUndo,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.asset(GameConfig.getIconAsset('undo2.png'), width: 80, height: 40),
                        Positioned(
                          right: 12,
                          child: Text('$undoCount', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: _useHint,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.asset(GameConfig.getIconAsset('hint.png'), width: 80, height: 40),
                        Positioned(
                          right: 12,
                          child: Text('$hintsCount', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () {
                      final adService = ref.read(adServiceProvider);
                      adService.showRewardedAd(
                        onRewardEarned: () {
                          if (mounted) {
                            final currentIndex = availableThemes.indexWhere((t) => t.id == selectedTheme.id);
                            final nextIndex = (currentIndex + 1) % availableThemes.length;
                            ref.read(selectedThemeProvider.notifier).setTheme(availableThemes[nextIndex]);
                          }
                        },
                        onAdNotReady: () {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Ad is still loading, try again in a moment'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                      );
                    },
                    child: Image.asset(GameConfig.getIconAsset('theme.png'), width: 40, height: 40),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 60),
        Text(
          '${gameState.correctMatches} / ${gameState.currentLevel.slotCount}',
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: [Shadow(blurRadius: 12, color: Colors.black)],
          ),
        ),
      ],
    );
  }

  Widget _buildCansGrid(List<List<Can>> rows, GameState gameState, GameNotifier gameNotifier) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: rows.asMap().entries.map((entry) {
        final rowIndex = entry.key;
        final baseIndex = rowIndex == 0 ? 0 : rows[0].length;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: entry.value.asMap().entries.map((canEntry) {
              final index = baseIndex + canEntry.key;
              final canWidth = GameConfig.getResponsiveCanWidth(context, entry.value.length);
              final canHeight = GameConfig.getResponsiveCanHeight(canWidth);

              final bool isCorrect =
                  canEntry.value.color == gameState.currentLevel.secretSequence[index].color;

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: RepaintBoundary(
                  child: GestureDetector(
                    onTap: () {
                      gameNotifier.selectCan(index);
                    },
                    child: DragTarget<int>(
                      onAcceptWithDetails: (details) => gameNotifier.swapCans(details.data, index),
                      builder: (context, candidateData, rejectedData) => Draggable<int>(
                        data: index,
                        feedback: Material(
                          color: Colors.transparent,
                          child: SizedBox(
                            width: canWidth,
                            height: canHeight,
                            child: CanWidget(
                              can: canEntry.value, 
                              isDragged: true, 
                              itemsInRow: entry.value.length,
                              isCorrect: isCorrect,
                            ),
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.2,
                          child: CanWidget(
                            can: canEntry.value,
                            itemsInRow: entry.value.length,
                            isCorrect: isCorrect,
                          ),
                        ),
                        child: CanWidget(
                          can: canEntry.value,
                          isSelected: gameState.selectedCanIndex == index,
                          itemsInRow: entry.value.length,
                          isCorrect: isCorrect,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  void _showWinDialog(BuildContext context, GameState state) {
    ref.read(audioServiceProvider).playWin();
    final stars = calculateStars(
      slotCount: state.currentLevel.slotCount,
      movesCount: state.movesCount,
    );

    ref.read(persistenceServiceProvider).saveStarsForLevel(
      state.currentLevel.levelNumber,
      stars,
    );

    showLottieOnTop(context, GameConfig.confetti);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          showLottieOnTop(dialogContext, GameConfig.confetti);
        });
        return WinDialog(
          moves: state.movesCount,
          stars: stars,
          elapsedSeconds:
              state.difficulty == Difficulty.hard ? state.elapsedSeconds : null,
          onHomeTap: () {
            Navigator.pop(dialogContext);
            Navigator.pop(context);
          },
          onNextLevelTap: () {
            Navigator.pop(dialogContext);
            ref.read(gameProvider.notifier).nextLevel();
          },
        );
      },
    );
  }

  Widget _buildReferenceRow(List<Can> sequence) {
    final refRows = _splitIntoRows(sequence);

    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: refRows.map((row) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: row.map((can) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                  child: CanWidget(can: can, isSmall: true),
                );
              }).toList(),
            ),
          );
        }).toList(),
      ),
    );
  }
}