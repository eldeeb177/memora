import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test_app/features/game/domain/game_entities.dart';

/// المصدر الوحيد للحقيقة (Single Source of Truth) لكل الإعدادات المحفوظة.
///
/// أي قيمة محفوظة بالتطبيق (صوت، موسيقى، اهتزاز، ثيم، تقدّم اللعبة) تُقرأ
/// وتُكتب من هون فقط. لا يوجد أي كلاس آخر يحتفظ بنسخته الخاصة من هذه القيم.
///
/// ChangeNotifier بسيط عشان أي واجهة تستمع لتغييرات القيم القابلة للتبديل
/// (صوت، موسيقى، اهتزاز، تلميحات...) تتحدث تلقائياً بدون setState() يدوي.
///
/// مهم: أي setter بيغيّر قيمة ممكن تُعرض بواجهة (زي أيقونة مفعّلة/معطّلة)
/// لازم يستدعي notifyListeners() وإلا الواجهة ما بتتحدث إلا لو انبنت من
/// جديد (مثال: فتح/إغلاق نافذة الإعدادات).
class PersistenceService extends ChangeNotifier {
  final SharedPreferences _prefs;

  PersistenceService(this._prefs);

  static const String _keyHighestLevel = 'highestUnlockedLevel';
  static const String _keySoundEnabled = 'isSoundEnabled';
  static const String _keyMusicEnabled = 'isMusicEnabled';
  static const String _keyVibrationEnabled = 'isVibrationEnabled';
  static const String _keyThemeId = 'selectedThemeId';
  static const String _keyEasySlotsIndex = 'easySlotsIndex';
  static const String _keyHintsCount = 'hintsCount';
  static const String _keyUndoCount = 'undoCount';

  static const int defaultHintsCount = 5;
  static const int defaultUndoCount = 10;

  // --- تقدّم اللعبة (المستوى الأعلى الذي وصل له اللاعب) ---
  //
  // يُستخدم هذا الرقم لتحديد من أي مستوى يبدأ اللاعب عند اختيار الصعوبة
  // "متوسط" أو "صعب" من شاشة البداية (استكمال التقدّم بدل البدء من 1 كل
  // مرة). وضع "سهل" مستقل تماماً (Free Play بدون مستويات).
  int get highestUnlockedLevel => _prefs.getInt(_keyHighestLevel) ?? 1;
  int getUnlockedLevel() => highestUnlockedLevel;
  Future<void> setHighestUnlockedLevel(int level) =>
      _prefs.setInt(_keyHighestLevel, level);

  // --- الصوت ---
  bool get isSoundEnabled => _prefs.getBool(_keySoundEnabled) ?? true;
  Future<void> setSoundEnabled(bool enabled) async {
    await _prefs.setBool(_keySoundEnabled, enabled);
    notifyListeners();
  }

  // --- الموسيقى ---
  bool get isMusicEnabled => _prefs.getBool(_keyMusicEnabled) ?? true;
  Future<void> setMusicEnabled(bool enabled) async {
    await _prefs.setBool(_keyMusicEnabled, enabled);
    notifyListeners();
  }

  // --- الاهتزاز ---
  bool get isVibrationEnabled => _prefs.getBool(_keyVibrationEnabled) ?? true;
  Future<void> setVibrationEnabled(bool enabled) async {
    await _prefs.setBool(_keyVibrationEnabled, enabled);
    notifyListeners();
  }

  // --- الثيم المختار ---
  String get selectedThemeId => _prefs.getString(_keyThemeId) ?? 'cans';
  Future<void> setSelectedThemeId(String themeId) =>
      _prefs.setString(_keyThemeId, themeId);

  // --- عدد القطع المحفوظ لوضع "سهل" بشاشة البداية ---
  int get easySlotsIndex => _prefs.getInt(_keyEasySlotsIndex) ?? 1;
  Future<void> setEasySlotsIndex(int index) =>
      _prefs.setInt(_keyEasySlotsIndex, index);

  // --- عدد التلميحات المتبقية (مستقل عن أي شاشة، يُحفظ دائماً) ---
  int get hintsCount => _prefs.getInt(_keyHintsCount) ?? defaultHintsCount;

  Future<void> setHintsCount(int count) async {
    await _prefs.setInt(_keyHintsCount, count);
    notifyListeners();
  }

  // --- عدد مرات التراجع المتبقية ---
  int get undoCount => _prefs.getInt(_keyUndoCount) ?? defaultUndoCount;

  Future<void> setUndoCount(int count) async {
    await _prefs.setInt(_keyUndoCount, count);
    notifyListeners();
  }

  static const String _keyLevelStarsPrefix = 'level_stars_';

  /// جلب النجوم للمرحلة
  int getStarsForLevel(int levelNumber) {
    return _prefs.getInt('$_keyLevelStarsPrefix$levelNumber') ?? 0;
  }

  /// حفظ النجوم (يحفظ القيمة الأعلى فقط)
  Future<void> saveStarsForLevel(int levelNumber, int stars) async {
    final currentStars = getStarsForLevel(levelNumber);
    if (stars > currentStars) {
      await _prefs.setInt('$_keyLevelStarsPrefix$levelNumber', stars);
      notifyListeners();
    }
  }

  static const String _keyLevelSlotsPrefix = 'level_slots_';
  static const String _keyLevelDifficultyPrefix = 'level_diff_';

  /// حفظ بيانات المستوى (عدد العلب والصعوبة)
  Future<void> saveLevelConfig(int levelNumber, int slotCount, String difficulty) async {
    await _prefs.setInt('$_keyLevelSlotsPrefix$levelNumber', slotCount);
    await _prefs.setString('$_keyLevelDifficultyPrefix$levelNumber', difficulty);
  }

  /// جلب عدد العلب المخصص للمستوى
  int getSlotsForLevel(int levelNumber) {
    return _prefs.getInt('$_keyLevelSlotsPrefix$levelNumber') ?? ((4 + (levelNumber % 8)).clamp(4, 12));
  }

  /// جلب صعوبة المستوى (افتراضي medium)
  Difficulty getDifficultyForLevel(int levelNumber) {
    final diffStr = _prefs.getString('$_keyLevelDifficultyPrefix$levelNumber');
    if (diffStr == null) return Difficulty.medium;
    return Difficulty.values.firstWhere(
      (e) => e.name == diffStr,
      orElse: () => Difficulty.medium,
    );
  }
}

/// يُهيَّأ إجبارياً بـ main() قبل تشغيل التطبيق عبر overrideWith.
///
/// ChangeNotifierProvider عشان أي واجهة تراقب قيمة قابلة للتبديل (زي
/// الصوت/الموسيقى/الاهتزاز/التلميحات) تتحدث تلقائياً بدون setState() يدوي.
final persistenceServiceProvider = ChangeNotifierProvider<PersistenceService>((ref) {
  throw UnimplementedError(
    'PersistenceService لازم يتم تهيئته بـ main() قبل تشغيل التطبيق '
    '(عبر persistenceServiceProvider.overrideWith).',
  );
});