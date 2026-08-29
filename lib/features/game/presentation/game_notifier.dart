import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/core/services/audio_service.dart';
import 'package:test_app/core/services/persistence_service.dart';
import 'package:test_app/features/game/domain/game_entities.dart';
import 'package:test_app/features/shop/domain/item_theme_model.dart';
import 'package:test_app/features/shop/presentation/selected_theme_notifier.dart';

class GameNotifier extends Notifier<GameState> {
  final Random _random = Random();
  Timer? _ticker;

  @override
  GameState build() {
    ref.onDispose(() => _ticker?.cancel());
    // الوضع الافتراضي عند فتح التطبيق
    return _generateNewState(1, Difficulty.easy, 4);
  }

  /// بدء لعبة جديدة من شاشة البداية.
  ///
  /// يتم اختيار ثيم عشوائي وتطبيقه عند بدء كل لعبة جديدة.
  void startGame(Difficulty difficulty, int slots) {
    // 💡 اختيار وتطبيق ثيم عشوائي من الثيمات المتاحة
    final randomTheme = availableThemes[_random.nextInt(availableThemes.length)];
    ref.read(selectedThemeProvider.notifier).setTheme(randomTheme);

    final startLevel = difficulty == Difficulty.easy
        ? 1
        : ref.read(persistenceServiceProvider).highestUnlockedLevel;

    state = _generateNewState(startLevel, difficulty, slots);
    _syncTicker();
  }

  /// الانتقال للمرحلة التالية (يحافظ على إعدادات المستوى السهل، ويولّد
  /// عشوائياً للمتوسط والصعب)
  void nextLevel() {
    final nextLevelNumber = state.currentLevel.levelNumber + 1;
    state = _generateNewState(
      nextLevelNumber,
      state.difficulty,
      state.currentSlots, // يُستخدم فقط لوضع السهل
    );
    _syncTicker();
  }
/// بدء مستوى محدد باسمه/رقمه وقراءة إعداداته من PersistenceService
  void startLevel(int levelNumber) {
    final persistence = ref.read(persistenceServiceProvider);
    
    // جلب الإعدادات المحفوظة سابقاً أو التوليد الافتراضي
    final difficulty = persistence.getDifficultyForLevel(levelNumber);
    final slots = persistence.getSlotsForLevel(levelNumber);

    final randomTheme = availableThemes[_random.nextInt(availableThemes.length)];
    ref.read(selectedThemeProvider.notifier).setTheme(randomTheme);

    state = _generateNewState(levelNumber, difficulty, slots);
    _syncTicker();
  }

  /// توليد حالة اللعبة وحفظ إعدادات المستوى المختار
  GameState _generateNewState(int levelNumber, Difficulty difficulty, int slots) {
    int actualSlots = slots;

    if (difficulty == Difficulty.medium && slots == 4) {
      actualSlots = 5 + _random.nextInt(6);
    } else if (difficulty == Difficulty.hard && slots == 4) {
      actualSlots = 7 + _random.nextInt(6);
    }

    // حفظ إعدادات المستوى لاسترجاعها بنفس العلب والصعوبة لاحقاً
    ref.read(persistenceServiceProvider).saveLevelConfig(
      levelNumber,
      actualSlots,
      difficulty.name,
    );

    final level = _generateLevel(levelNumber, difficulty, actualSlots);

    List<Can> shuffledRow;
    do {
      shuffledRow = List<Can>.from(level.secretSequence)..shuffle(_random);
    } while (_countMatches(shuffledRow, level.secretSequence) > 0);

    return GameState(
      currentLevel: level,
      playerRow: shuffledRow,
      difficulty: difficulty,
      currentSlots: actualSlots,
      movesCount: 0,
      elapsedSeconds: 0,
    );
  }

  GameLevel _generateLevel(int levelNumber, Difficulty difficulty, int slots) {
    final selectedTheme = ref.read(selectedThemeProvider);
    final int availableCount = min(selectedTheme.itemsCount, CanColor.values.length);
    final availableColors = CanColor.values.take(availableCount).toList();
    final int safeSlots = min(slots, availableCount);

    List<CanColor> colors;

    if (difficulty == Difficulty.easy) {
      // السهل: يُسمح بتكرار القطع
      colors = List.generate(
        safeSlots,
        (_) => availableColors[_random.nextInt(availableColors.length)],
      );
    } else {
      // المتوسط والصعب: قطع فريدة (لا تكرار)
      final shuffledColors = List<CanColor>.from(availableColors)..shuffle(_random);
      colors = shuffledColors.take(safeSlots).toList();
    }

    final sequence = List.generate(
      safeSlots,
      (index) => Can(id: 'can_$index', color: colors[index]),
    );

    return GameLevel(levelNumber: levelNumber, slotCount: safeSlots, secretSequence: sequence);
  }

  int _countMatches(List<Can> row, List<Can> secret) {
    int matches = 0;
    for (int i = 0; i < row.length; i++) {
      if (row[i].color == secret[i].color) matches++;
    }
    return matches;
  }

  void selectCan(int index) {
    if (state.selectedCanIndex == null) {
      ref.read(audioServiceProvider).playTap();
      state = state.copyWith(selectedCanIndex: index);
    } else {
      swapCans(state.selectedCanIndex!, index);
    }
  }

  void swapCans(int index1, int index2) {
    ref.read(audioServiceProvider).playSwap();

    final previousRow = List<Can>.from(state.playerRow);
    final newPlayerRow = List<Can>.from(state.playerRow);
    final temp = newPlayerRow[index1];
    newPlayerRow[index1] = newPlayerRow[index2];
    newPlayerRow[index2] = temp;

    final newMovesCount = state.movesCount + 1;
    var newSecretSequence = state.currentLevel.secretSequence;

    if (state.difficulty == Difficulty.hard && newMovesCount % 5 == 0) {
      newSecretSequence = _shuffleUnmatchedPair(newPlayerRow, newSecretSequence);
    }

    // إضافة الترتيب الحالي إلى سجل الحركات
    final updatedHistory = List<List<Can>>.from(state.moveHistory)..add(previousRow);

    final newState = state.copyWith(
      currentLevel: state.currentLevel.copyWith(secretSequence: newSecretSequence),
      playerRow: newPlayerRow,
      movesCount: newMovesCount,
      moveHistory: updatedHistory, // حفظ السجل المحدث
    );

    _triggerHapticFeedback(previousMatches: state.correctMatches, newState: newState);
    state = newState;

    if (newState.isLevelComplete) {
      _unlockNextLevelIfNeeded(newState.currentLevel.levelNumber);
      _ticker?.cancel();
    }
  }

  /// التراجع عن آخر حركة وإزالتها من السجل
  bool undoLastMove() {
    if (state.moveHistory.isEmpty) return false;

    // جلب آخر حالة وحذفها من القائمة
    final history = List<List<Can>>.from(state.moveHistory);
    final lastRow = history.removeLast();

    state = state.copyWith(
      playerRow: lastRow,
      movesCount: state.movesCount > 0 ? state.movesCount - 1 : 0,
      moveHistory: history,
    );
    return true;
  }

  List<Can> _shuffleUnmatchedPair(List<Can> playerRow, List<Can> secretSequence) {
    final unmatchedIndices = <int>[
      for (int i = 0; i < playerRow.length; i++)
        if (playerRow[i].color != secretSequence[i].color) i,
    ];

    if (unmatchedIndices.length < 2) return secretSequence;

    unmatchedIndices.shuffle(_random);
    final i1 = unmatchedIndices[0];
    final i2 = unmatchedIndices[1];

    final newSequence = List<Can>.from(secretSequence);
    final temp = newSequence[i1];
    newSequence[i1] = newSequence[i2];
    newSequence[i2] = temp;
    return newSequence;
  }

  void _triggerHapticFeedback({
    required int previousMatches,
    required GameState newState,
  }) {
    final isVibrationEnabled = ref.read(persistenceServiceProvider).isVibrationEnabled;
    if (!isVibrationEnabled) return;

    if (newState.isLevelComplete) {
      HapticFeedback.heavyImpact();
    } else if (newState.correctMatches > previousMatches) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  void _unlockNextLevelIfNeeded(int completedLevelNumber) {
    final persistence = ref.read(persistenceServiceProvider);
    final nextLevel = completedLevelNumber + 1;
    if (nextLevel > persistence.highestUnlockedLevel) {
      persistence.setHighestUnlockedLevel(nextLevel);
    }
  }

  void _syncTicker() {
    _ticker?.cancel();
    if (state.difficulty != Difficulty.hard) return;

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      state = state.copyWith(
        elapsedSeconds: state.elapsedSeconds + 1,
        keepSelectedCanIndex: true,
      );
    });
  }

  
  
}

final gameProvider = NotifierProvider<GameNotifier, GameState>(GameNotifier.new);