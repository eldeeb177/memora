import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/game/domain/game_entities.dart';
import 'persistence_service.dart';

/// يقف بين منطق اللعبة (`GameNotifier`) وطبقة التخزين الخام
/// (`PersistenceService`)، ويحمل كل "قرارات" التقدّم في اللعبة في مكان
/// واحد: هل نفتح المستوى التالي؟ هل النجوم الجديدة أفضل من المحفوظة؟
///
/// قبل هذا الفصل، كان `GameNotifier` يستدعي `PersistenceService` مباشرة
/// في أكثر من مكان (حفظ إعدادات المستوى، فتح المستوى التالي، حفظ
/// النجوم)، فكانت قصة "متى وكيف يتقدّم اللاعب" موزّعة بين ملفين. الآن
/// `GameNotifier` لا يعرف تفاصيل التخزين إطلاقاً — فقط يُخبر هذه الخدمة
/// "انتهى هذا المستوى بهذا الأداء"، وهي تقرر الباقي. هذا يسمح أيضاً
/// باختبار قواعد فتح المستويات دون الحاجة لمحاكاة `SharedPreferences`
/// (طالما استُبدلت [PersistenceService] بنسخة مزيّفة تنفّذ نفس الواجهة).
class LevelProgressionService {
  final PersistenceService _persistence;

  LevelProgressionService(this._persistence);

  /// يُستدعى عند بدء أي مستوى (توليد جديد) لحفظ إعداداته الفعلية
  /// (عدد القطع المُولَّد فعلياً، والصعوبة) بحيث تُستعاد كما هي إن عاد
  /// اللاعب لنفس المستوى لاحقاً.
  void recordLevelConfig({
    required int levelNumber,
    required int actualSlots,
    required Difficulty difficulty,
  }) {
    _persistence.saveLevelConfig(levelNumber, actualSlots, difficulty.name);
  }

    /// يُستدعى عند اكتمال مستوى بنجاح: يحفظ أفضل عدد نجوم، ويفتح المستوى
  /// التالي لو لم يكن مفتوحاً من قبل.
  ///
  /// وضع [Difficulty.easy] نظام حر تماماً (Free Play): لا يُسجَّل أي
  /// تقدّم دائم له إطلاقاً — لا نجوم، ولا فتح مستوى تالٍ، ولا ظهور في
  /// شاشة اختيار المستوى. القرار هنا (وليس في الواجهة) لأن هذه الخدمة
  /// هي المصدر الوحيد لقواعد "متى وكيف يتقدّم اللاعب".
  void onLevelCompleted({
    required int completedLevelNumber,
    required int stars,
    required Difficulty difficulty,
  }) {
    if (difficulty == Difficulty.easy) return;

    _persistence.saveStarsForLevel(completedLevelNumber, stars);

    final nextLevel = completedLevelNumber + 1;
    if (nextLevel > _persistence.highestUnlockedLevel) {
      _persistence.setHighestUnlockedLevel(nextLevel);
    }
  }

  /// من أي مستوى يجب أن يبدأ اللاعب عند اختيار صعوبة "متوسط" أو "صعب"
  /// من شاشة البداية (استكمال التقدّم بدل البدء من 1 كل مرة).
  int startingLevelFor(Difficulty difficulty) {
    if (difficulty == Difficulty.easy) return 1;
    return _persistence.highestUnlockedLevel;
  }

  /// الإعدادات المحفوظة لمستوى محدد (أو الافتراضية لو أول مرة يُفتح).
  ({int slots, Difficulty difficulty}) configFor(int levelNumber) {
    return (
      slots: _persistence.getSlotsForLevel(levelNumber),
      difficulty: _persistence.getDifficultyForLevel(levelNumber),
    );
  }
}

final levelProgressionServiceProvider = Provider<LevelProgressionService>((ref) {
  final persistence = ref.watch(persistenceServiceProvider);
  return LevelProgressionService(persistence);
});
