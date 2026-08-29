import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/core/services/audio_service.dart';
import 'package:test_app/core/services/audio_settings_provider.dart';
import '../../../core/config/game_config.dart';
import '../../../core/services/persistence_service.dart';

/// نافذة الإعدادات: صوت، موسيقى، اهتزاز.
class SettingsDialog extends ConsumerStatefulWidget {
  const SettingsDialog({super.key});

  @override
  ConsumerState<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends ConsumerState<SettingsDialog> {
  @override
  Widget build(BuildContext context) {
    final audioService = ref.read(audioServiceProvider);
    final persistence = ref.read(persistenceServiceProvider);
    final audioSettings = ref.watch(audioSettingsProvider);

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
                    // زر المؤثرات الصوتية (SFX)
                    _buildToggleButton(
                      iconOn: 'sound_on.png',
                      iconOff: 'sound_off.png',
                      isActive: audioSettings.isSoundEnabled,
                      onTap: () {
                        audioService.playTap();
                        ref
                            .read(audioSettingsProvider.notifier)
                            .toggleSound(!audioSettings.isSoundEnabled);
                      },
                    ),
                    // زر الموسيقى الخلفية (BGM)
                    _buildToggleButton(
                      iconOn: 'music_on.png',
                      iconOff: 'music_off.png',
                      isActive: audioSettings.isMusicEnabled,
                      onTap: () {
                        audioService.playTap();
                        final newValue = !audioSettings.isMusicEnabled;
                        ref
                            .read(audioSettingsProvider.notifier)
                            .toggleMusic(newValue);
                        audioService.toggleMusic(newValue);
                      },
                    ),
                    // زر الاهتزاز
                    _buildToggleButton(
                      iconOn: 'vibration_on.png',
                      iconOff: 'vibration_off.png',
                      isActive: persistence.isVibrationEnabled,
                      onTap: () async {
                        audioService.playTap();
                        await persistence.setVibrationEnabled(
                            !persistence.isVibrationEnabled);
                        if (mounted) setState(() {});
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
              child: Image.asset(GameConfig.getIconAsset('cancel.png'),
                  width: 44, height: 44),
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