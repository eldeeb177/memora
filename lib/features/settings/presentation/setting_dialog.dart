import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/core/services/audio_service.dart';
import '../../../core/config/game_config.dart';
import '../../../core/services/persistence_service.dart';

/// نافذة الإعدادات: صوت، موسيقى، اهتزاز.
///
/// ConsumerWidget عادي (لا حاجة لـ State محلي) — كل قيمة معروضة مقروءة
/// مباشرة من AudioService/PersistenceService، وأي تغيير يعيد بناء الواجهة
/// تلقائياً عبر Riverpod بدون setState() يدوي.
class SettingsDialog extends ConsumerWidget {
  const SettingsDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // كلا الـ providers من نوع ChangeNotifierProvider، فأي notifyListeners()
    // بـ AudioService أو PersistenceService يعيد بناء هالواجهة تلقائياً.
    // final audioService = ref.watch(audioServiceProvider);
    final audioService = ref.watch(audioServiceProvider);
    final persistence = ref.watch(persistenceServiceProvider);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 340,
            height: 240,
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(GameConfig.getIconAsset('dialog.png')),
                fit: BoxFit.fill,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'SETTINGS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2.0,
                    shadows: [Shadow(blurRadius: 8, color: Colors.black)],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildToggleButton(
                      iconOn: 'sound_on.png',
                      iconOff: 'sound_off.png',
                      isActive: persistence.isSoundEnabled,
                      onTap: () {
                       audioService.playTap();
                       audioService.toggleSound(!persistence.isSoundEnabled);
                      },
                    ),
                    _buildToggleButton(
                      iconOn: 'music_on.png',
                      iconOff: 'music_off.png',
                      isActive: persistence.isMusicEnabled,
                      onTap: () {
                        audioService.playTap();
                        audioService.toggleMusic(!persistence.isMusicEnabled);
                      },
                    ),
                    _buildToggleButton(
                      iconOn: 'vibration_on.png',
                      iconOff: 'vibration_off.png',
                      isActive: persistence.isVibrationEnabled,
                      onTap: () {
                        audioService.playTap();
                        persistence.setVibrationEnabled(!persistence.isVibrationEnabled);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            top: -12,
            right: -12,
            child: GestureDetector(
              onTap: () {
                audioService.playTap();
                Navigator.of(context).pop();
              },
              child: Image.asset(GameConfig.getIconAsset('cancel.png'), width: 44, height: 44),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton({
    required String iconOn,
    required String iconOff,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 150),
        child: Image.asset(
          GameConfig.getIconAsset(isActive ? iconOn : iconOff),
          key: ValueKey<bool>(isActive),
          width: 64,
          height: 64,
        ),
      ),
    );
  }
}
