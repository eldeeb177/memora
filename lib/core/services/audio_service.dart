import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:test_app/core/config/game_config.dart';
import 'package:test_app/core/services/audio_settings_provider.dart';
import 'package:test_app/core/services/persistence_service.dart';

/// نظام صوت مبسّط ومخصص لهدف واحد فقط:
/// تشغيل موسيقى خلفية (BGM) + مؤثرات صوتية (SFX) عشوائية.
///
/// لا يوجد هنا أي مراقبة لموقع التشغيل (position)، ولا أي
/// Timer.periodic، ولا أي Stream بيتسمع باستمرار — وده اللي كان
/// السبب الحقيقي وراء الـ Lag المستمر في المكتبة القديمة
/// (audioplayers كانت بتعمل polling داخلي مستمر عبر Platform
/// Channel لكل AudioPlayer instance حتى بدون استخدام صريح من الكود).
///
/// كل مؤثرات الصوت (SFX) الآن تُحمَّل مسبقاً (Preload) مرة واحدة فقط عند
/// بدء التطبيق عبر مجموعة مشغلات مخصصة، واحد لكل ملف صوت. التشغيل بعد
/// كده مجرد seek(0) + play() فوري بدون أي setAsset() متكرر كان بيسبب
/// تأخير محسوس (خصوصاً بالنقرات المتتالية السريعة).
class AudioService with WidgetsBindingObserver {

  final Ref _ref;
  final Random _random = Random();

  // مشغل واحد للموسيقى الخلفية (يتكرر في حلقة).
  late final AudioPlayer _bgmPlayer;

  // مشغل مُحمَّل مسبقاً لكل ملف SFX — لا حاجة لإعادة setAsset() عند
  // التشغيل. المفتاح هو مسار الملف كما هو مُعرَّف بـ GameConfig.
  final Map<String, AudioPlayer> _sfxPlayers = {};

  int? _lastTapIndex;
  int? _lastSwapIndex;
  int? _lastWinIndex;

  bool _isInitialized = false;

  AudioService(this._ref) {
    WidgetsBinding.instance.addObserver(this);
    _initAudio();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_isInitialized) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _bgmPlayer.pause();
    } else if (state == AppLifecycleState.resumed) {
      final isMusicEnabled = _ref.read(audioSettingsProvider).isMusicEnabled;
      if (isMusicEnabled) {
        _bgmPlayer.play();
      }
    }
  }

  Future<void> _initAudio() async {
    try {
      // --- إعداد مشغل الموسيقى الخلفية ---
      _bgmPlayer = AudioPlayer();

      await _bgmPlayer.setLoopMode(LoopMode.one);
      await _bgmPlayer.setVolume(0.5);
      await _bgmPlayer.setAsset('assets/${GameConfig.bgMusic}');

      // --- Preload لكل ملفات المؤثرات الصوتية دفعة واحدة ---
      // كل الأصوات القصيرة (tap/swap/win) بيتحمّلوا مرة واحدة بالتوازي هنا.
      // بعد كده أي نداء playTap/playSwap/playWin بيستخدم مشغل جاهز فعلياً
      // بدون أي تحميل جديد.
      final allSfxPaths = [
        ...GameConfig.tapSounds,
        ...GameConfig.swapSounds,
        ...GameConfig.winSounds,
      ];

      await Future.wait(allSfxPaths.map((path) async {
        final player = AudioPlayer();
        try {
          await player.setVolume(1.0);
          await player.setAsset('assets/$path');
          _sfxPlayers[path] = player;
        } catch (e) {
          debugPrint('Error preloading SFX ($path): $e');
        }
      }));

      _isInitialized = true;
    } catch (e) {
      debugPrint('Error initializing AudioService: $e');
    }
  }

  // --- إدارة الموسيقى الخلفية (BGM) ---

  Future<void> startMusic() async {
    if (!_isInitialized) return;

    final isMusicEnabled = _ref.read(audioSettingsProvider).isMusicEnabled;
    if (!isMusicEnabled) return;

    try {
      if (!_bgmPlayer.playing) {
        await _bgmPlayer.play();
      }
    } catch (e) {
      debugPrint('Error starting BGM: $e');
    }
  }

  Future<void> stopMusic() async {
    if (!_isInitialized) return;
    try {
      await _bgmPlayer.stop();
    } catch (e) {
      debugPrint('Error stopping BGM: $e');
    }
  }

  Future<void> toggleMusic(bool enabled) async {
    await _ref.read(persistenceServiceProvider).setMusicEnabled(enabled);
    if (!_isInitialized) return;

    if (enabled) {
      await startMusic();
    } else {
      await _bgmPlayer.pause();
    }
  }

  Future<void> toggleSound(bool enabled) async {
    await _ref.read(persistenceServiceProvider).setSoundEnabled(enabled);
  }

  // --- تشغيل المؤثرات الصوتية (SFX) عشوائياً ---

  void _playRandomSFX(
    List<String> soundList,
    int? lastIndex,
    Function(int) setLastIndex,
  ) {
    if (!_isInitialized || soundList.isEmpty) return;

    final isSoundEnabled = _ref.read(audioSettingsProvider).isSoundEnabled;
    if (!isSoundEnabled) return;

    int nextIndex;
    do {
      nextIndex = _random.nextInt(soundList.length);
    } while (nextIndex == lastIndex && soundList.length > 1);

    setLastIndex(nextIndex);
    final soundPath = soundList[nextIndex];

    final player = _sfxPlayers[soundPath];
    if (player == null) {
      // لم يُحمَّل الملف مسبقاً لسبب ما (فشل preload) — نتجاهل التشغيل
      // بصمت بدل تحميله الآن بشكل متزامن، تفادياً لأي تأخير بالواجهة.
      debugPrint('SFX not preloaded, skipping: $soundPath');
      return;
    }

    // fire-and-forget: الملف محمَّل مسبقاً بالفعل، فقط نعيد المؤشر للبداية
    // ونشغّل — لا يوجد أي انتظار على تحميل شبكة/ديسك هنا.
    player.seek(Duration.zero);
    player.play().catchError((e) {
      debugPrint('Error playing SFX ($soundPath): $e');
    });
  }

  /// تشغيل صوت Tap عشوائي
  void playTap() => _playRandomSFX(
        GameConfig.tapSounds,
        _lastTapIndex,
        (idx) => _lastTapIndex = idx,
      );

  /// تشغيل صوت Swap عشوائي
  void playSwap() => _playRandomSFX(
        GameConfig.swapSounds,
        _lastSwapIndex,
        (idx) => _lastSwapIndex = idx,
      );

  /// تشغيل صوت Win عشوائي
  void playWin() => _playRandomSFX(
        GameConfig.winSounds,
        _lastWinIndex,
        (idx) => _lastWinIndex = idx,
      );

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_isInitialized) {
      _bgmPlayer.dispose();
      for (final player in _sfxPlayers.values) {
        player.dispose();
      }
    }
  }
}

final audioServiceProvider = Provider<AudioService>((ref) {
  final service = AudioService(ref);
  ref.onDispose(() => service.dispose());
  return service;
});