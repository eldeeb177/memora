import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/core/services/audio_service.dart';
import 'package:test_app/core/services/level_progression_service.dart';
import 'package:test_app/core/services/persistence_service.dart';
import 'package:test_app/core/utils/ad_ui_helpers.dart';
import 'package:test_app/core/utils/time_format.dart';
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

/// شاشة اللعب الرئيسية: تعرض الخلفية، الشريط العلوي، شبكة العلب،
/// وصف التسلسل السري (Hint)، وتُدير نافذة الفوز عند إتمام المستوى.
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

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_secretRevealDuration, () {
      if (mounted) setState(() => _showSecretSequence = false);
    });
  }

  void _goHome() {
    ref.read(audioServiceProvider).playTap();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  void _openSettings() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => const SettingsDialog(),
    );
  }

  void _useUndo() {
    final persistence = ref.read(persistenceServiceProvider);
    final currentUndoCount = persistence.undoCount;

    if (currentUndoCount > 0) {
      final didUndo = ref.read(gameProvider.notifier).undoLastMove();
      if (!didUndo) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No moves to undo!'),
            duration: Duration(seconds: 1),
          ),
        );
        return;
      }
      persistence.setUndoCount(currentUndoCount - 1);
      return;
    }

    claimRewardOrShowAd(
      ref,
      context,
      isMounted: () => mounted,
      onReward: () => ref.read(persistenceServiceProvider).setUndoCount(10),
    );
  }

  void _useHint() {
    final persistence = ref.read(persistenceServiceProvider);
    final currentHints = persistence.hintsCount;

    if (currentHints > 0) {
      persistence.setHintsCount(currentHints - 1);
      setState(() => _showSecretSequence = true);
      _startHideTimer();
      return;
    }

    claimRewardOrShowAd(
      ref,
      context,
      isMounted: () => mounted,
      onReward: () =>
          ref.read(persistenceServiceProvider).setHintsCount(currentHints + 5),
    );
  }

    /// زر "تبديل الثيم" أثناء اللعب: يطلب إعلاناً دائماً، ثم يختار ثيماً
  /// عشوائياً من *كل* الثيمات ما عدا المعروض حالياً — بغض النظر عن
  /// كونه مملوكاً بالفعل أو لا — ويفعّله فوراً.
  ///
  /// القاعدة الموحّدة (لو مفتوح: لا تجديد للمدة، لو مقفل: يُمنح مدة
  /// جديدة كاملة) مطبَّقة مركزياً في
  /// [SelectedThemeNotifier.activateAndSelect]، فهذه الدالة لا تحتاج
  /// معرفة إن كان الثيم الناتج مملوكاً أصلاً أم لا — نفس السلوك تماماً
  /// المستخدم من صفحة المتجر.
  void _randomlySwitchTheme(ItemThemeModel currentTheme) {
    claimRewardOrShowAd(
      ref,
      context,
      isMounted: () => mounted,
      onReward: () {
        final candidates =
            availableThemes.where((t) => t.id != currentTheme.id).toList();
        if (candidates.isEmpty) return; // ثيم واحد فقط بكل اللعبة (حالة نادرة)

        final nextTheme = candidates[Random().nextInt(candidates.length)];
        ref.read(selectedThemeProvider.notifier).activateAndSelect(nextTheme);
      },
    );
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
      if (mounted) _showWinDialog(next);
    });
  }

  void _showWinDialog(GameState state) {
  ref.read(audioServiceProvider).playWin();
  final stars = calculateStars(
    slotCount: state.currentLevel.slotCount,
    movesCount: state.movesCount,
  );

  ref.read(levelProgressionServiceProvider).onLevelCompleted(
        completedLevelNumber: state.currentLevel.levelNumber,
        stars: stars,
        difficulty: state.difficulty,
      );

  ConfettiHandle? confettiHandle;
  var dialogClosed = false;

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final handle =
            await showLottieOnTop(dialogContext, GameConfig.confetti);
        if (dialogClosed) {
          // الشاشة اتقفلت قبل ما الكونفيتي يخلص تجهيزه، امسحه على طول
          handle.dispose();
        } else {
          confettiHandle = handle;
        }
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
  ).then((_) {
    // بيتنفذ لما شاشة الفوز تتقفل بأي طريقة: Home، Next Level، أو زرار الرجوع
    dialogClosed = true;
    confettiHandle?.dispose();
  });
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _goHome();
      },
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                selectedTheme.bgPath,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
            SafeArea(
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: _GameTopBar(
                      gameState: gameState,
                      hintsCount: persistence.hintsCount,
                      undoCount: persistence.undoCount,
                      onHomeTap: _goHome,
                      onSettingsTap: _openSettings,
                      onUndoTap: _useUndo,
                      onHintTap: _useHint,
                      onThemeTap: () => _randomlySwitchTheme(selectedTheme),                    ),
                  ),
                  Align(
                    alignment: Alignment.center,
                    child: _CansGrid(
                      playerRow: gameState.playerRow,
                      gameState: gameState,
                      gameNotifier: gameNotifier,
                      theme: selectedTheme,
                    ),
                  ),
                  Positioned(
                    bottom: GameScreenSpacing.referenceRowBottomOffset,
                    left: 0,
                    right: 0,
                    child: AnimatedOpacity(
                      duration: GameScreenSpacing.revealFadeDuration,
                      opacity: _showSecretSequence ? 1.0 : 0.0,
                      child: _ReferenceRow(
                        sequence: gameState.currentLevel.secretSequence,
                        theme: selectedTheme,
                      ),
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
}

/// ثوابت المسافات والأحجام الخاصة بتخطيط شاشة اللعب، مجمّعة في مكان
/// واحد بدل تكرارها كأرقام سايبة (magic numbers) في كل مكان بالشاشة.
class GameScreenSpacing {
  const GameScreenSpacing._();

  static const double topBarHeight = 70.0;
  static const double topBarHorizontalPadding = 12.0;
  static const double iconSpacing = 6.0;
  static const double scoreTopSpacing = 60.0;
  static const double referenceRowBottomOffset = 120.0;
  static const Duration revealFadeDuration = Duration(milliseconds: 250);

  static const double smallIconSize = 40.0;
  static const double counterIconWidth = 80.0;
  static const double counterIconHeight = 40.0;
  static const double levelIconWidth = 110.0;
  static const double levelIconHeight = 40.0;
}

/// يقسّم صفاً واحداً من العلب إلى صف أو صفّين، بحد أقصى 6 عناصر بالصف
/// الواحد. مشترك بين شبكة اللعب الفعلية وصف المرجع (Hint).
List<List<Can>> _splitIntoRows(List<Can> row) {
  if (row.length <= 6) return [row];
  final mid = (row.length / 2).ceil();
  return [row.sublist(0, mid), row.sublist(mid)];
}

/// الشريط العلوي: أزرار الرئيسية/الإعدادات، رقم المستوى والمؤقت،
/// أزرار التلميح/التراجع/تبديل الثيم، وعداد النقاط.
class _GameTopBar extends StatelessWidget {
  final GameState gameState;
  final int hintsCount;
  final int undoCount;
  final VoidCallback onHomeTap;
  final VoidCallback onSettingsTap;
  final VoidCallback onUndoTap;
  final VoidCallback onHintTap;
  final VoidCallback onThemeTap;

  const _GameTopBar({
    required this.gameState,
    required this.hintsCount,
    required this.undoCount,
    required this.onHomeTap,
    required this.onSettingsTap,
    required this.onUndoTap,
    required this.onHintTap,
    required this.onThemeTap,
  });

  @override
  Widget build(BuildContext context) {
    final showTimer = gameState.difficulty == Difficulty.hard;

    return Column(
      children: [
        SizedBox(
          height: GameScreenSpacing.topBarHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GameScreenSpacing.topBarHorizontalPadding,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    _IconButton(asset: 'home1.png', onTap: onHomeTap),
                    const SizedBox(width: GameScreenSpacing.iconSpacing),
                    _IconButton(asset: 'settings.png', onTap: onSettingsTap),
                    const SizedBox(width: GameScreenSpacing.iconSpacing),
                    _LevelLabel(gameState: gameState, showTimer: showTimer),
                  ],
                ),
                Row(
                  children: [
                    _CounterButton(
                      asset: 'undo2.png',
                      count: undoCount,
                      onTap: onUndoTap,
                    ),
                    const SizedBox(width: GameScreenSpacing.iconSpacing),
                    _CounterButton(
                      asset: 'hint.png',
                      count: hintsCount,
                      onTap: onHintTap,
                    ),
                    const SizedBox(width: GameScreenSpacing.iconSpacing),
                    _IconButton(asset: 'theme.png', onTap: onThemeTap),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: GameScreenSpacing.scoreTopSpacing),
        Text(
          '${gameState.correctMatches} / ${gameState.currentLevel.slotCount}',
          style: const TextStyle(
            fontSize: GameConfig.scoreFontSize,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: [Shadow(blurRadius: 12, color: Colors.black)],
          ),
        ),
      ],
    );
  }
}

/// زر أيقونة بسيط بدون عدّاد (رئيسية، إعدادات، تبديل ثيم).
class _IconButton extends StatelessWidget {
  final String asset;
  final VoidCallback onTap;

  const _IconButton({required this.asset, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Image.asset(
        GameConfig.getIconAsset(asset),
        width: GameScreenSpacing.smallIconSize,
        height: GameScreenSpacing.smallIconSize,
      ),
    );
  }
}

/// زر أيقونة مع عدّاد رقمي فوقه (تلميح، تراجع).
class _CounterButton extends StatelessWidget {
  final String asset;
  final int count;
  final VoidCallback onTap;

  const _CounterButton({
    required this.asset,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            GameConfig.getIconAsset(asset),
            width: GameScreenSpacing.counterIconWidth,
            height: GameScreenSpacing.counterIconHeight,
          ),
          Positioned(
            right: 12,
            child: Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// عرض رقم المستوى الحالي (أو "FREE TO PLAY") داخل أيقونة lvl.png مع المؤقت الاختياري.
class _LevelLabel extends StatelessWidget {
  final GameState gameState;
  final bool showTimer;

  const _LevelLabel({required this.gameState, required this.showTimer});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Image.asset(
              GameConfig.getIconAsset('lvl.png'),
              width: GameScreenSpacing.levelIconWidth,
              height: GameScreenSpacing.levelIconHeight,
            ),
            Text(
              gameState.difficulty == Difficulty.easy
                  ? 'FREE TO PLAY'
                  : 'Level ${gameState.currentLevel.levelNumber}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                shadows: [Shadow(blurRadius: 4, color: Colors.black)],
              ),
            ),
          ],
        ),
        if (showTimer) ...[
          const SizedBox(width: GameScreenSpacing.iconSpacing),
          Text(
            formatDuration(gameState.elapsedSeconds),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(blurRadius: 6, color: Colors.black)],
            ),
          ),
        ],
      ],
    );
  }
}
/// شبكة العلب القابلة للّمس والسحب/الإفلات لتبديل مواقعها.
class _CansGrid extends StatelessWidget {
  final List<Can> playerRow;
  final GameState gameState;
  final GameNotifier gameNotifier;
  final ItemThemeModel theme;

  const _CansGrid({
    required this.playerRow,
    required this.gameState,
    required this.gameNotifier,
    required this.theme,

  });

  @override
  Widget build(BuildContext context) {
    final rows = _splitIntoRows(playerRow);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (rowIndex, rowItems) in rows.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (itemIndex, can) in rowItems.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: _DraggableCan(
                      can: can,
                      index: (rowIndex == 0 ? 0 : rows[0].length) + itemIndex,
                      itemsInRow: rowItems.length,
                      gameState: gameState,
                      gameNotifier: gameNotifier,
                      theme: theme,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// عنصر واحد قابل للسحب والإفلات ضمن شبكة اللعب: يدعم اللمس للاختيار
/// والسحب للتبديل المباشر مع أي عنصر آخر.
class _DraggableCan extends StatelessWidget {
  final Can can;
  final int index;
  final int itemsInRow;
  final GameState gameState;
  final GameNotifier gameNotifier;
    final ItemThemeModel theme;


  const _DraggableCan({
    required this.can,
    required this.index,
    required this.itemsInRow,
    required this.gameState,
    required this.gameNotifier,
    required this.theme,

  });

  @override
  Widget build(BuildContext context) {
    final canWidth = GameConfig.getResponsiveCanWidth(context, itemsInRow);
    final canHeight = GameConfig.getResponsiveCanHeight(canWidth);
    final isCorrect =
        can.piece == gameState.currentLevel.secretSequence[index].piece;

    return RepaintBoundary(
      child: GestureDetector(
        onTap: () => gameNotifier.selectCan(index),
        child: DragTarget<int>(
          onAcceptWithDetails: (details) =>
              gameNotifier.swapCans(details.data, index),
          builder: (context, candidateData, rejectedData) => Draggable<int>(
            data: index,
            feedback: Material(
              color: Colors.transparent,
              child: SizedBox(
                width: canWidth,
                height: canHeight,
                child: CanWidget(
                  index: index,
                  theme: theme,
                  isDragged: true,
                  itemsInRow: itemsInRow,
                  isCorrect: isCorrect,
                ),
              ),
            ),
            childWhenDragging: Opacity(
              opacity: 0.2,
              child: CanWidget(
                index: index,
                theme: theme,
                itemsInRow: itemsInRow,
                isCorrect: isCorrect,
              ),
            ),
              child: CanWidget(
              theme: theme,
              index: index,
              itemsInRow: itemsInRow,
              isCorrect: isCorrect,
            ),
          ),
        ),
      ),
    );
  }
}

/// صف مرجعي صغير يعرض التسلسل السري كتلميح مؤقت أعلى الشاشة.
class _ReferenceRow extends StatelessWidget {
  final List<Can> sequence;
  final ItemThemeModel theme;

  const _ReferenceRow({required this.sequence, required this.theme});

  @override
  Widget build(BuildContext context) {
    final rows = _splitIntoRows(sequence);

    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final can in row)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.0),
                      child: CanWidget(can: can,theme: theme, isSmall: true),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
