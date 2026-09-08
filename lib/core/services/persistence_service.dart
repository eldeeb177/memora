import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test_app/core/config/difficulty_config.dart';
import 'package:test_app/features/game/domain/game_entities.dart';
import 'dart:convert';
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
  static const String _keyLastDifficulty = 'lastSelectedDifficulty';
  static const String _keyHintsCount = 'hintsCount';
  static const String _keyUndoCount = 'undoCount';
  static const String defaultThemeId = 'cans';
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
  //
  // notifyListeners() هنا اتفاق ثابت مع بقية الملف: أي قيمة قد تُعرض
  // بواجهة حيّة (حتى لو تُقرأ حالياً بـ .read() فقط عند التهيئة) تستدعي
  // notifyListeners() دائماً، بدل ترك القرار عرضة للنسيان لاحقاً لو
  // تحوّلت شاشة ما لاستخدام .watch() على هذه القيمة.
  String get selectedThemeId => _prefs.getString(_keyThemeId) ?? defaultThemeId;
  Future<void> setSelectedThemeId(String themeId) async {
    await _prefs.setString(_keyThemeId, themeId);
    notifyListeners();
  }

  // --- فتح الثيمات المؤقت (Temporary Theme Unlock) ---
  //
  // كل ثيم (باستثناء الافتراضي، المجاني دائماً) له وقت انتهاء صلاحية
  // فتح مستقل خاص به، مخزَّن كـ "طابع زمني" (milliseconds since epoch)
  // داخل خريطة واحدة بصيغة JSON. هذا يسمح بإضافة ثيمات جديدة مستقبلاً
  // بدون أي تعديل على PersistenceService نفسه.
  static const String _keyThemeUnlocks = 'themeUnlockTimestamps';

  Map<String, int> _readUnlockMap() {
    final raw = _prefs.getString(_keyThemeUnlocks);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((key, value) => MapEntry(key, value as int));
    } catch (_) {
      // بيانات تالفة أو بصيغة قديمة غير متوقعة: نتجاهلها بأمان بدل
      // تعطيل التطبيق بالكامل.
      return {};
    }
  }

  Future<void> _writeUnlockMap(Map<String, int> map) async {
    await _prefs.setString(_keyThemeUnlocks, jsonEncode(map));
  }

  /// هل الثيم [themeId] مفتوح الآن؟ (الثيم الافتراضي مفتوح دائماً).
  bool isThemeUnlocked(String themeId) {
    if (themeId == defaultThemeId) return true;
    final expiryMillis = _readUnlockMap()[themeId];
    if (expiryMillis == null) return false;
    return DateTime.now().millisecondsSinceEpoch < expiryMillis;
  }

  /// الوقت المتبقي لفتح الثيم [themeId]، أو null لو غير مفتوح أصلاً
  /// أو كان الثيم الافتراضي (مفتوح دائماً بلا مؤقت).
  Duration? remainingUnlockTime(String themeId) {
    if (themeId == defaultThemeId) return null;
    final expiryMillis = _readUnlockMap()[themeId];
    if (expiryMillis == null) return null;
    final remaining = DateTime.fromMillisecondsSinceEpoch(expiryMillis)
        .difference(DateTime.now());
    return remaining.isNegative ? null : remaining;
  }

  /// يفتح الثيم [themeId] لمدة [duration] بدءاً من الآن (يستبدل أي مدة
  /// سابقة متبقية، ولا يجمعها معها).
  Future<void> unlockTheme(String themeId, Duration duration) async {
    final map = _readUnlockMap();
    map[themeId] =
        DateTime.now().add(duration).millisecondsSinceEpoch;
    await _writeUnlockMap(map);
    notifyListeners();
  }
    /// القاعدة الموحّدة لتفعيل أي ثيم، سواء اختاره اللاعب يدوياً من
  /// المتجر أو خرج عشوائياً من زر التبديل أثناء اللعب:
  ///
  /// - لو الثيم مفتوح بالفعل (حتى لو باقي له وقت قصير جداً): لا نلمس
  ///   مدة صلاحيته إطلاقاً، فقط نعتبره "جاهزاً للعب به".
  /// - لو الثيم مقفل (منتهي الصلاحية أو لم يُفتح من قبل): نمنحه مدة
  ///   جديدة كاملة [ThemeUnlockConfig.unlockDuration] بدءاً من الآن.
  ///
  /// لا تستدعي [unlockTheme] مباشرة من أي واجهة؛ استخدم هذه الدالة
  /// دائماً حتى تبقى القاعدة (عدم تجديد مدة ثيم مفتوح أصلاً) مطبَّقة
  /// في مكان واحد فقط، بدل تكرارها بكل مكان يفتح ثيماً.
  Future<void> activateTheme(String themeId, Duration unlockDuration) async {
    if (!isThemeUnlocked(themeId)) {
      await unlockTheme(themeId, unlockDuration);
    }
    // ملاحظة: تفعيل الثيم كـ "الثيم المعروض حالياً" مسؤولية
    // SelectedThemeNotifier.setTheme، وليس هذه الدالة — هي فقط تضمن
    // أن الثيم *مملوك* قبل أن يُفعَّل.
  }

  

  // --- عدد القطع المحفوظ لوضع "سهل" بشاشة البداية ---
  int get easySlotsIndex => _prefs.getInt(_keyEasySlotsIndex) ?? 1;
  Future<void> setEasySlotsIndex(int index) async {
    await _prefs.setInt(_keyEasySlotsIndex, index);
    notifyListeners();
  }
  // --- آخر صعوبة اختارها اللاعب بشاشة البداية ---
  Difficulty get lastSelectedDifficulty {
    final name = _prefs.getString(_keyLastDifficulty);
    if (name == null) return Difficulty.easy;
    return Difficulty.values.firstWhere(
      (d) => d.name == name,
      orElse: () => Difficulty.easy,
    );
  }

  Future<void> setLastSelectedDifficulty(Difficulty difficulty) async {
    await _prefs.setString(_keyLastDifficulty, difficulty.name);
    notifyListeners();
  }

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

  /// جلب عدد العلب المخصص للمستوى.
  ///
  /// القيمة الافتراضية (عند عدم وجود إعداد محفوظ بعد) تأتي من
  /// [defaultSlotsForLevel] في `difficulty_config.dart` — المصدر
  /// الوحيد لهذا الحساب في المشروع بأكمله. قبل هذا التوحيد كان هذا
  /// الملف يحسب نفس القيمة بصيغة مختلفة عن `GameNotifier`، وكان
  /// الاثنان قابلين للتعارض بصمت.
  int getSlotsForLevel(int levelNumber) {
    return _prefs.getInt('$_keyLevelSlotsPrefix$levelNumber') ??
        defaultSlotsForLevel(levelNumber);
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