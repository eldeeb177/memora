import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test_app/features/game/domain/game_entities.dart';

/// ثوابت مفاتيح التخزين لمنع الأخطاء النصية (Typos)
class StorageKeys {
  const StorageKeys._();

  static const String highestLevel = 'highestUnlockedLevel';
  static const String soundEnabled = 'isSoundEnabled';
  static const String musicEnabled = 'isMusicEnabled';
  static const String vibrationEnabled = 'isVibrationEnabled';
  static const String themeId = 'selectedThemeId';
  static const String easySlotsIndex = 'easySlotsIndex';
  static const String hintsCount = 'hintsCount';
  static const String undoCount = 'undoCount';

  static const String levelStarsPrefix = 'level_stars_';
  static const String levelSlotsPrefix = 'level_slots_';
  static const String levelDifficultyPrefix = 'level_diff_';
}

/// المصدر الوحيد للبيانات التخزينية المباشرة (Pure Data Layer).
/// 
/// تم فصل إدارة الحالة عن التخزين وإلغاء ChangeNotifier والاعتماد على Riverpod عادي.
class PersistenceService {
  final SharedPreferences _prefs;

  PersistenceService(this._prefs);

  static const int defaultHintsCount = 5;
  static const int defaultUndoCount = 10;

  // --- دوال عامة (Generic Helpers) لتمرير وقراءة القيم بسهولة ---

  T _getValue<T>(String key, T defaultValue) {
    if (T == bool) {
      return (_prefs.getBool(key) ?? defaultValue) as T;
    } else if (T == int) {
      return (_prefs.getInt(key) ?? defaultValue) as T;
    } else if (T == String) {
      return (_prefs.getString(key) ?? defaultValue) as T;
    }
    return defaultValue;
  }

  Future<bool> _setValue<T>(String key, T value) async {
    if (value is bool) {
      return await _prefs.setBool(key, value);
    } else if (value is int) {
      return await _prefs.setInt(key, value);
    } else if (value is String) {
      return await _prefs.setString(key, value);
    }
    return false;
  }

  // --- تقدّم اللعبة والمستويات ---

  int get highestUnlockedLevel =>
      _getValue<int>(StorageKeys.highestLevel, 1);

  int getUnlockedLevel() => highestUnlockedLevel;

  Future<bool> setHighestUnlockedLevel(int level) =>
      _setValue<int>(StorageKeys.highestLevel, level);

  // --- إعدادات الصوت، الموسيقى، والاهتزاز ---

  bool get isSoundEnabled =>
      _getValue<bool>(StorageKeys.soundEnabled, true);

  Future<bool> setSoundEnabled(bool enabled) =>
      _setValue<bool>(StorageKeys.soundEnabled, enabled);

  bool get isMusicEnabled =>
      _getValue<bool>(StorageKeys.musicEnabled, true);

  Future<bool> setMusicEnabled(bool enabled) =>
      _setValue<bool>(StorageKeys.musicEnabled, enabled);

  bool get isVibrationEnabled =>
      _getValue<bool>(StorageKeys.vibrationEnabled, true);

  Future<bool> setVibrationEnabled(bool enabled) =>
      _setValue<bool>(StorageKeys.vibrationEnabled, enabled);

  // --- الثيمات وتوليد الصعوبة ---

  String get selectedThemeId =>
      _getValue<String>(StorageKeys.themeId, 'cans');

  Future<bool> setSelectedThemeId(String themeId) =>
      _setValue<String>(StorageKeys.themeId, themeId);

  int get easySlotsIndex =>
      _getValue<int>(StorageKeys.easySlotsIndex, 1);

  Future<bool> setEasySlotsIndex(int index) =>
      _setValue<int>(StorageKeys.easySlotsIndex, index);

  // --- التلميحات والتراجعات ---

  int get hintsCount =>
      _getValue<int>(StorageKeys.hintsCount, defaultHintsCount);

  Future<bool> setHintsCount(int count) =>
      _setValue<int>(StorageKeys.hintsCount, count);

  int get undoCount =>
      _getValue<int>(StorageKeys.undoCount, defaultUndoCount);

  Future<bool> setUndoCount(int count) =>
      _setValue<int>(StorageKeys.undoCount, count);

  // --- تقدم النجوم والمراحل ---

  int getStarsForLevel(int levelNumber) {
    return _getValue<int>('${StorageKeys.levelStarsPrefix}$levelNumber', 0);
  }

  Future<void> saveStarsForLevel(int levelNumber, int stars) async {
    final currentStars = getStarsForLevel(levelNumber);
    if (stars > currentStars) {
      await _setValue<int>('${StorageKeys.levelStarsPrefix}$levelNumber', stars);
    }
  }

  Future<void> saveLevelConfig(
      int levelNumber, int slotCount, String difficulty) async {
    await _setValue<int>('${StorageKeys.levelSlotsPrefix}$levelNumber', slotCount);
    await _setValue<String>(
        '${StorageKeys.levelDifficultyPrefix}$levelNumber', difficulty);
  }

  int getSlotsForLevel(int levelNumber) {
    return _getValue<int>(
      '${StorageKeys.levelSlotsPrefix}$levelNumber',
      (4 + (levelNumber % 8)).clamp(4, 12),
    );
  }

  Difficulty getDifficultyForLevel(int levelNumber) {
    final diffStr = _getValue<String?>(
      '${StorageKeys.levelDifficultyPrefix}$levelNumber',
      null,
    );
    if (diffStr == null) return Difficulty.medium;
    return Difficulty.values.firstWhere(
      (e) => e.name == diffStr,
      orElse: () => Difficulty.medium,
    );
  }
}

/// Provider جديد وسريع ممتد من `Provider` العادي بدل `ChangeNotifierProvider` المهجور
final persistenceServiceProvider = Provider<PersistenceService>((ref) {
  throw UnimplementedError(
    'PersistenceService يجب تهيئته في main.dart عبر overrideWithValue',
  );
});