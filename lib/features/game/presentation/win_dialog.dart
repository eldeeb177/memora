import 'package:flutter/material.dart';
import '../../../core/config/game_config.dart';

class WinDialog extends StatelessWidget {
  final int moves;
  final int stars;
  final int? elapsedSeconds;
  final VoidCallback onHomeTap;
  final VoidCallback onNextLevelTap;

  const WinDialog({
    super.key,
    required this.moves,
    required this.stars,
    this.elapsedSeconds,
    required this.onHomeTap,
    required this.onNextLevelTap,
  });

  static String _formatTime(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final validStars = stars.clamp(1, 3);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) onHomeTap();
      },
      child: Stack(
        children: [
        
          // --- نافذة الفوز الرئيسية ---
          Center(
            child: Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // --- الحاوية الرئيسية للخلفية والمحتويات ---
                  Container(
                    width: 400,
                    height: 400,
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage(GameConfig.getIconAsset('winscreen.png')),
                        fit: BoxFit.contain,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 50),
                        const Text(
                          'STAGE CLEAR!',
                          style: TextStyle(
                            color: Colors.amber,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2.0,
                            shadows: [Shadow(blurRadius: 8, color: Colors.black)],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              'Moves          $moves  ',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (elapsedSeconds != null) ...[
                              const Divider(
                                indent: 90.0,
                                endIndent: 90.0,
                                color: Colors.white30,
                                thickness: 1,
                                height: 12,
                              ),
                              Text(
                                '  Time        ${_formatTime(elapsedSeconds!)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 45),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            const SizedBox(width: 78),
                            GestureDetector(
                              onTap: onHomeTap,
                              child: Container(
                                color: const Color.fromARGB(0, 255, 193, 7),
                                child: const SizedBox(width: 125, height: 50),
                              ),
                            ),
                            const SizedBox(width: 50),
                            GestureDetector(
                              onTap: onNextLevelTap,
                              child: Container(
                                color: const Color.fromARGB(0, 68, 137, 255),
                                child: const SizedBox(width: 140, height: 50),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // --- صورة النجوم متموضعة فوق الحافة العلوية ---
                  Positioned(
                    top: 0,
                    child: Image.asset(
                      GameConfig.getIconAsset('star$validStars.png'),
                      height: 75,
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}