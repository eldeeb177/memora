import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/core/config/difficulty_config.dart';
import 'package:test_app/core/services/audio_service.dart';
import 'package:test_app/core/services/google_ad.dart';
import 'package:test_app/core/services/level_progression_service.dart';
import 'package:test_app/core/services/persistence_service.dart';
import 'package:test_app/features/game/domain/game_entities.dart';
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
  /// نقرأ [adServiceProvider] هنا فقط لضمان بدء تحميل إعلان المكافأة في
  /// الخلفية من هذه اللحظة بالضبط (Riverpod كسول: لا يُنشئ AdService،
  /// وبالتالي لا يبدأ التحميل، إلا عند أول قراءة فعلية لهذا الـ
  /// Provider من أي مكان بالتطبيق). هذا يمنح التحميل ثواني إضافية
  /// أثناء الانتقال البصري لشاشة اللعب، بدل انتظار اللاعب لحظة ضغطه
  /// الفعلي على "تلميح" أو زر الثيم.
void startGame(Difficulty difficulty, int slots) {
    // تأخير بسيط قبل بدء تحميل الإعلان: تحميل WebView الداخلي لـ SDK
    // الإعلانات عملية ثقيلة نسبياً على أجهزة متوسطة الأداء، وقد تتزامن
    // مع أول رسم/تحميل لشاشة اللعبة نفسها فتسبب تهنيجاً ملحوظاً في أول
    // ثوانٍ. تأخير بسيط يمنح اللعبة فرصة الاستقرار بصرياً أولاً.
    Future.delayed(const Duration(seconds: 30), () {
      ref.read(adServiceProvider);
    });

    final startLevel =
        ref.read(levelProgressionServiceProvider).startingLevelFor(difficulty);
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

   /// بدء مستوى محدد باسمه/رقمه وقراءة إعداداته من [LevelProgressionService].
  ///
  /// forceSlots: true دائماً هنا — هذا المسار الوحيد الذي يعني "استعد
  /// نفس المستوى كما تركه اللاعب" (من شاشة اختيار المستوى)، وليس
  /// "ولّد لي نسخة جديدة عشوائية من هذا الرقم".
  void startLevel(int levelNumber) {
    final config = ref.read(levelProgressionServiceProvider).configFor(levelNumber);
    state = _generateNewState(
      levelNumber,
      config.difficulty,
      config.slots,
      forceSlots: true,
    );
    _syncTicker();
  }

  
  /// توليد حالة اللعبة وحفظ إعدادات المستوى المختار.
  ///
  /// عدد القطع الفعلي يُشتق من [kDifficultyTiers] — مصدر الحقيقة الوحيد
  /// لمنحنى الصعوبة في المشروع بأكمله (راجع `difficulty_config.dart`).
  /// [requestedSlots] يُحترَم كما هو فقط في وضع "سهل"؛ في "متوسط"
  /// و"صعب" هو مجرد قيمة مبدئية تُستبدل بقيمة عشوائية ضمن مدى الصعوبة.
    /// [forceSlots]: true عند استعادة مستوى محفوظ مسبقاً (زيارة ثانية عبر
  /// شاشة اختيار المستوى) — يعني "احترم requestedSlots كما هو حرفياً،
  /// حتى لو الصعوبة medium/hard". false عند توليد مستوى جديد لأول مرة
  /// (بدء لعبة، أو next level) — في هذه الحالة يبقى السلوك الأصلي: عدد
  /// القطع عشوائي ضمن مدى الصعوبة (باستثناء وضع easy، الذي يحترم دائماً
  /// الاختيار اليدوي للاعب بغض النظر عن forceSlots).
  GameState _generateNewState(
    int levelNumber,
    Difficulty difficulty,
    int requestedSlots, {
    bool forceSlots = false,
  }) {
    final tier = kDifficultyTiers[difficulty]!;
    final actualSlots = (difficulty == Difficulty.easy || forceSlots)
        ? requestedSlots
        : tier.randomSlotCount(_random.nextInt);

    // حفظ إعدادات المستوى لاسترجاعها بنفس العلب والصعوبة لاحقاً. عند
    // forceSlots (استعادة مستوى محفوظ) هذا يعيد كتابة نفس القيمة التي
    // قرأناها للتو — عملية بلا أثر فعلي (no-op)، لكن إبقاءها هنا (بدل
    // تخصيصها بشرط إضافي) يحافظ على "نقطة حفظ واحدة فقط" لعدد القطع في
    // كل المسارات، بدل تشتيت الحفظ بين أكثر من مكان.
    ref.read(levelProgressionServiceProvider).recordLevelConfig(
          levelNumber: levelNumber,
          actualSlots: actualSlots,
          difficulty: difficulty,
        );

    final level = _generateLevel(levelNumber, difficulty, actualSlots, tier);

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

  GameLevel _generateLevel(
    int levelNumber,
    Difficulty difficulty,
    int slots,
    DifficultyTier tier,
  ) {
    final selectedTheme = ref.read(selectedThemeProvider);
    final int availableCount = min(selectedTheme.itemsCount, kAllPieceIds.length);
    final availablePieces = kAllPieceIds.take(availableCount).toList();
    final int safeSlots = min(slots, availableCount);

    List<PieceId> pieces;

    if (tier.allowDuplicateColors) {
      pieces = List.generate(
        safeSlots,
        (_) => availablePieces[_random.nextInt(availablePieces.length)],
      );
    } else {
      // قطع فريدة (لا تكرار)
      final shuffledPieces = List<PieceId>.from(availablePieces)..shuffle(_random);
      pieces = shuffledPieces.take(safeSlots).toList();
    }

    final sequence = List.generate(
      safeSlots,
      (index) => Can(id: 'can_$index', piece: pieces[index]),
    );

    return GameLevel(levelNumber: levelNumber, slotCount: safeSlots, secretSequence: sequence);
  }

  int _countMatches(List<Can> row, List<Can> secret) {
    int matches = 0;
    for (int i = 0; i < row.length; i++) {
      if (row[i].piece == secret[i].piece) matches++;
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
        if (playerRow[i].piece != secretSequence[i].piece) i,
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
