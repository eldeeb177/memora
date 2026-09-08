import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/core/config/audio_config.dart';
import 'package:test_app/core/services/persistence_service.dart';

/// ============================================================
/// == للتبديل بين التصميمين ==
/// == 1) ACTIVE (الحالي): مشغل مخصص لكل صوت tap/swap + مشغل    ==
/// ==    واحد مشترك لـ win.                                     ==
/// == 2) EXPERIMENTAL: مشغل واحد فقط لكل مؤثرات SFX (tap+swap+  ==
/// ==    win) مجتمعة.                                            ==
/// ==                                                            ==
/// == يوجد 4 نقاط تبديل في هذا الملف، ابحث عن "TOGGLE POINT"    ==
/// == (1 إلى 4). في كل نقطة: أحط علامة تعليق /* */ حول كتلة     ==
/// == ACTIVE بالكامل، وأزل علامة التعليق عن كتلة EXPERIMENTAL.  ==
/// == لازم تبدّل الأربع نقط مع بعض، مش نقطة واحدة بس، وإلا       ==
/// == الكود مش هيشتغل صح.                                        ==
/// ============================================================
class AudioService with WidgetsBindingObserver {
  final Ref _ref;
  final Random _random = Random();

  late final AudioPlayer _bgmPlayer;

  // ============================================================
  // == TOGGLE POINT 1: متغيرات المشغلات ==
  // ============================================================

  // --- ACTIVE ---
  // مشغل مخصص لكل ملف مؤثر tap/swap (المفتاح = مسار الملف).
  final Map<String, AudioPlayer> _sfxPlayers = {};
  // مشغل واحد مشترك لكل أصوات الفوز.
  late final AudioPlayer _winPlayer;
  // --- END ACTIVE ---

  /*
  // --- EXPERIMENTAL ---
  // مشغل واحد فقط لكل مؤثرات SFX (tap + swap + win) مجتمعة.
  late final AudioPlayer _allSfxPlayer;
  // --- END EXPERIMENTAL ---
  */

  // ============================================================
  // == END TOGGLE POINT 1 ==
  // ============================================================

  bool _isInitialized = false;

  int? _lastTapIndex;
  int? _lastSwapIndex;
  int? _lastWinIndex;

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
      final isMusicEnabled =
          _ref.read(persistenceServiceProvider).isMusicEnabled;
      if (isMusicEnabled) {
        _bgmPlayer.resume();
      }
    }
  }

  /// إيقاف تتبع موضع التشغيل لأي مشغل (السبب الجذري للهنج المكتشف
  /// سابقًا في FramePositionUpdater).
  void _disablePositionTracking(AudioPlayer player) {
    player.positionUpdater = TimerPositionUpdater(
      getPosition: player.getCurrentPosition,
      interval: const Duration(days: 1),
    );
  }

  Future<void> _initAudio() async {
    try {
      await AudioPlayer.global.setAudioContext(AudioContext(
        android: const AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: const {AVAudioSessionOptions.mixWithOthers},
        ),
      ));

      // --- إعداد مشغل الموسيقى الخلفية (زي ما هو في التصميمين) ---
      _bgmPlayer = AudioPlayer(playerId: 'bgm');
      _disablePositionTracking(_bgmPlayer);
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(0.5);
      await _bgmPlayer.setSource(AssetSource(AudioConfig.bgMusic));

      // ============================================================
      // == TOGGLE POINT 2: تهيئة مشغلات SFX ==
      // ============================================================

      // --- ACTIVE ---
      final tapAndSwapPaths = [
        ...AudioConfig.tapSounds,
        ...AudioConfig.swapSounds,
      ];
      for (final path in tapAndSwapPaths) {
        final player = AudioPlayer(playerId: 'sfx_$path');
        _disablePositionTracking(player);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource(path));
        _sfxPlayers[path] = player;
      }

      _winPlayer = AudioPlayer(playerId: 'sfx_win');
      _disablePositionTracking(_winPlayer);
      await _winPlayer.setReleaseMode(ReleaseMode.stop);
      // --- END ACTIVE ---

      /*
      // --- EXPERIMENTAL ---
      _allSfxPlayer = AudioPlayer(playerId: 'sfx_shared');
      _disablePositionTracking(_allSfxPlayer);
      await _allSfxPlayer.setReleaseMode(ReleaseMode.stop);
      // مفيش setSource هنا: كل تشغيلة (tap/swap/win) بتحدد مصدرها
      // بنفسها وقت النداء عبر stop + setSource + resume.
      // --- END EXPERIMENTAL ---
      */

      // ============================================================
      // == END TOGGLE POINT 2 ==
      // ============================================================

      _isInitialized = true;
      await startMusic();
    } catch (e) {
      debugPrint('Error initializing AudioService: $e');
    }
  }

  // --- إدارة الموسيقى الخلفية (BGM) ---

  Future<void> startMusic() async {
    if (!_isInitialized) return;
    final isMusicEnabled =
        _ref.read(persistenceServiceProvider).isMusicEnabled;
    if (!isMusicEnabled) return;
    try {
      if (_bgmPlayer.state != PlayerState.playing) {
        await _bgmPlayer.resume();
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

  /// إيقاف مؤقت للموسيقى مع الحفاظ على نقطة التوقف بالضبط (تُستخدم
  /// عند عرض إعلان). على عكس stopMusic()، لا تُصفَّر بداية المسار.
  Future<void> pauseMusicForAd() async {
    if (!_isInitialized) return;
    try {
      await _bgmPlayer.pause();
    } catch (e) {
      debugPrint('Error pausing BGM for ad: $e');
    }
  }

  /// استئناف الموسيقى من نفس نقطة التوقف بعد إغلاق الإعلان (تحترم
  /// إعداد المستخدم: لو أوقف الموسيقى بنفسه أثناء عرض الإعلان،
  /// نتركها متوقفة).
  Future<void> resumeMusicAfterAd() async {
    if (!_isInitialized) return;
    final isMusicEnabled =
        _ref.read(persistenceServiceProvider).isMusicEnabled;
    if (!isMusicEnabled) return;
    try {
      await _bgmPlayer.resume();
    } catch (e) {
      debugPrint('Error resuming BGM after ad: $e');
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

  Future<void> toggleVibration(bool enabled) async {
    await _ref.read(persistenceServiceProvider).setVibrationEnabled(enabled);
  }

  int _pickRandomIndex(int length, int? lastIndex) {
    if (length <= 1) return 0;
    int next;
    do {
      next = _random.nextInt(length);
    } while (next == lastIndex);
    return next;
  }

  // ============================================================
  // == TOGGLE POINT 3: تشغيل صوت Tap ==
  // ============================================================

  // --- ACTIVE ---
  void playTap() {
    if (!_isInitialized || AudioConfig.tapSounds.isEmpty) return;
    final isSoundEnabled =
        _ref.read(persistenceServiceProvider).isSoundEnabled;
    if (!isSoundEnabled) return;

    final index = _pickRandomIndex(AudioConfig.tapSounds.length, _lastTapIndex);
    _lastTapIndex = index;
    final path = AudioConfig.tapSounds[index];
    final player = _sfxPlayers[path];
    if (player == null) return;

    () async {
      try {
        await player.seek(Duration.zero);
        await player.resume();
      } catch (e) {
        debugPrint('Error playing tap SFX ($path): $e');
      }
    }();
  }
  // --- END ACTIVE ---

  /*
  // --- EXPERIMENTAL ---
  void playTap() {
    if (!_isInitialized || AudioConfig.tapSounds.isEmpty) return;
    final isSoundEnabled =
        _ref.read(persistenceServiceProvider).isSoundEnabled;
    if (!isSoundEnabled) return;

    final index = _pickRandomIndex(AudioConfig.tapSounds.length, _lastTapIndex);
    _lastTapIndex = index;
    final path = AudioConfig.tapSounds[index];

    () async {
      try {
        await _allSfxPlayer.stop();
        await _allSfxPlayer.setSource(AssetSource(path));
        await _allSfxPlayer.resume();
      } catch (e) {
        debugPrint('Error playing tap SFX ($path): $e');
      }
    }();
  }
  // --- END EXPERIMENTAL ---
  */

  // ============================================================
  // == END TOGGLE POINT 3 (Tap) ==
  // ============================================================

  // --- ACTIVE ---
  void playSwap() {
    if (!_isInitialized || AudioConfig.swapSounds.isEmpty) return;
    final isSoundEnabled =
        _ref.read(persistenceServiceProvider).isSoundEnabled;
    if (!isSoundEnabled) return;

    final index = _pickRandomIndex(AudioConfig.swapSounds.length, _lastSwapIndex);
    _lastSwapIndex = index;
    final path = AudioConfig.swapSounds[index];
    final player = _sfxPlayers[path];
    if (player == null) return;

    () async {
      try {
        await player.seek(Duration.zero);
        await player.resume();
      } catch (e) {
        debugPrint('Error playing swap SFX ($path): $e');
      }
    }();
  }
  // --- END ACTIVE ---

  /*
  // --- EXPERIMENTAL ---
  void playSwap() {
    if (!_isInitialized || AudioConfig.swapSounds.isEmpty) return;
    final isSoundEnabled =
        _ref.read(persistenceServiceProvider).isSoundEnabled;
    if (!isSoundEnabled) return;

    final index = _pickRandomIndex(AudioConfig.swapSounds.length, _lastSwapIndex);
    _lastSwapIndex = index;
    final path = AudioConfig.swapSounds[index];

    () async {
      try {
        await _allSfxPlayer.stop();
        await _allSfxPlayer.setSource(AssetSource(path));
        await _allSfxPlayer.resume();
      } catch (e) {
        debugPrint('Error playing swap SFX ($path): $e');
      }
    }();
  }
  // --- END EXPERIMENTAL ---
  */

  // ============================================================
  // == TOGGLE POINT 4: تشغيل صوت Win ==
  // ============================================================

  // --- ACTIVE ---
  void playWin() {
    if (!_isInitialized || AudioConfig.winSounds.isEmpty) return;
    final isSoundEnabled =
        _ref.read(persistenceServiceProvider).isSoundEnabled;
    if (!isSoundEnabled) return;

    final index = _pickRandomIndex(AudioConfig.winSounds.length, _lastWinIndex);
    _lastWinIndex = index;
    final path = AudioConfig.winSounds[index];

    () async {
      try {
        await _winPlayer.stop();
        await _winPlayer.setSource(AssetSource(path));
        await _winPlayer.resume();
      } catch (e) {
        debugPrint('Error playing win SFX ($path): $e');
      }
    }();
  }
  // --- END ACTIVE ---

  /*
  // --- EXPERIMENTAL ---
  void playWin() {
    if (!_isInitialized || AudioConfig.winSounds.isEmpty) return;
    final isSoundEnabled =
        _ref.read(persistenceServiceProvider).isSoundEnabled;
    if (!isSoundEnabled) return;

    final index = _pickRandomIndex(AudioConfig.winSounds.length, _lastWinIndex);
    _lastWinIndex = index;
    final path = AudioConfig.winSounds[index];

    () async {
      try {
        await _allSfxPlayer.stop();
        await _allSfxPlayer.setSource(AssetSource(path));
        await _allSfxPlayer.resume();
      } catch (e) {
        debugPrint('Error playing win SFX ($path): $e');
      }
    }();
  }
  // --- END EXPERIMENTAL ---
  */

  // ============================================================
  // == END TOGGLE POINT 4 (Win) ==
  // ============================================================

  // ============================================================
  // == TOGGLE POINT 5: dispose ==
  // ============================================================

  // --- ACTIVE ---
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_isInitialized) {
      _bgmPlayer.dispose();
      _winPlayer.dispose();
      for (final player in _sfxPlayers.values) {
        player.dispose();
      }
    }
  }
  // --- END ACTIVE ---

  /*
  // --- EXPERIMENTAL ---
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_isInitialized) {
      _bgmPlayer.dispose();
      _allSfxPlayer.dispose();
    }
  }
  // --- END EXPERIMENTAL ---
  */

  // ============================================================
  // == END TOGGLE POINT 5 ==
  // ============================================================
}

final audioServiceProvider = Provider<AudioService>((ref) {
  final service = AudioService(ref);
  ref.onDispose(() => service.dispose());
  return service;
});