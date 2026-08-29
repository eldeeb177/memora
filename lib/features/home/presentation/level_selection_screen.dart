import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/core/config/game_config.dart';
import 'package:test_app/core/services/audio_service.dart';
import 'package:test_app/core/services/persistence_service.dart';
import 'package:test_app/features/game/presentation/game_notifier.dart';
import 'package:test_app/features/game/presentation/game_screen.dart';

class LevelSelectionScreen extends ConsumerStatefulWidget {
  const LevelSelectionScreen({super.key});

  @override
  ConsumerState<LevelSelectionScreen> createState() =>
      _LevelSelectionScreenState();
}

class _LevelSelectionScreenState extends ConsumerState<LevelSelectionScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _showScrollToTop = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    // التركيز والتحريك إلى المستوى الحقيقي المفتوح بعد بناء الواجهة
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentLevel();
    });
  }

  void _onScroll() {
    // إظهار زر الصعود إذا نزل اللاعب مسافة 300 بكسل عن أعلى القائمة
    if (_scrollController.offset > 300 && !_showScrollToTop) {
      setState(() => _showScrollToTop = true);
    } else if (_scrollController.offset <= 300 && _showScrollToTop) {
      setState(() => _showScrollToTop = false);
    }
  }

  void _scrollToCurrentLevel() {
    final highestUnlocked =
        ref.read(persistenceServiceProvider).highestUnlockedLevel;

    // حساب الترتيب العكسي للوصول للمستوى المفتوح
    final totalLevels = highestUnlocked < 50 ? 50 : highestUnlocked + 10;
    final itemIndex = totalLevels - highestUnlocked;

    // تقدير ارتفاع الصف للتمرين التلقائي إليه
    final double rowHeight = 70.0;
    final double targetOffset = (itemIndex / 5).floor() * rowHeight;

    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        targetOffset.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollToTop() {
    ref.read(audioServiceProvider).playTap();
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  void _onLevelTap(int levelNumber, bool isUnlocked) {
    if (!isUnlocked) return;

    ref.read(audioServiceProvider).playTap();
    ref.read(gameProvider.notifier).startLevel(levelNumber);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const GameScreen()),
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final persistence = ref.watch(persistenceServiceProvider);
    final highestUnlocked = persistence.highestUnlockedLevel;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              GameConfig.startBackground,
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // الشريط العلوي
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () {
                          ref.read(audioServiceProvider).playTap();
                          Navigator.pop(context);
                        },
                        child: Image.asset(
                          GameConfig.getIconAsset('home1.png'),
                          width: 40,
                          height: 40,
                        ),
                      ),
                      const Text(
                        'SELECT LEVEL',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          shadows: [Shadow(blurRadius: 8, color: Colors.black)],
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),

                // شبكة التمرير الرأسي المستمر (من الأعلى للأقل)
                // شبكة التمرير الرأسي للمستويات المفتوحة فقط
                Expanded(
                  child: GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16.0),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: highestUnlocked, // عرض المستويات المفتوحة فقط
                    itemBuilder: (context, index) {
                      // بناء المستويات تنازلياً: أعلى مستوى مفتوح في الأعلى والمستوى 1 في الأسفل
                      final levelNumber = highestUnlocked - index;
                      final stars = persistence.getStarsForLevel(levelNumber);

                      return _buildLevelCard(levelNumber, stars);
                    },
                  ),
                ),
              ],
            ),
          ),

          // زر الصعود للأعلى (Scroll To Top) يظهر عند الحاجة فقط
          if (_showScrollToTop)
            Positioned(
              bottom: 24,
              right: 24,
              child: FloatingActionButton(
                mini: true,
                backgroundColor: Colors.amber,
                onPressed: _scrollToTop,
                child: const Icon(Icons.keyboard_arrow_up, color: Colors.black),
              ),
            ),
        ],
      ),
    );
  }

Widget _buildLevelCard(int levelNumber, int stars) {
    return GestureDetector(
      onTap: () => _onLevelTap(levelNumber, true),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.amber,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$levelNumber',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                return Icon(
                  i < stars ? Icons.star : Icons.star_border,
                  color: i < stars ? Colors.amber : Colors.grey,
                  size: 11,
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
  
  }
