import '../../features/game/domain/game_entities.dart';

/// وصف كامل لمستوى صعوبة واحد: مدى عدد القطع المسموح به، وهل يُسمح
/// بتكرار الألوان أم لا.
///
/// هذا الكلاس هو المصدر الوحيد للحقيقة بخصوص "منحنى الصعوبة" بالكامل.
/// أي مكان في المشروع يحتاج معرفة "كم قطعة يجب أن يحصل عليها هذا
/// المستوى؟" يجب أن يقرأ من [kDifficultyTiers] هنا، لا أن يحسب رقماً
/// بنفسه بأي صيغة أخرى — قبل هذا الملف كان هناك حسابان مختلفان لنفس
/// السؤال في `GameNotifier` و`PersistenceService`، وكانا قابلين للتعارض
/// بصمت. توحيد المصدر هنا يمنع تكرار هذا الخطأ مستقبلاً.
class DifficultyTier {
  final int minSlots;
  final int maxSlots;
  final bool allowDuplicateColors;

  const DifficultyTier({
    required this.minSlots,
    required this.maxSlots,
    required this.allowDuplicateColors,
  });

  /// يولّد عدد قطع عشوائي ضمن مدى هذا المستوى، باستخدام [random] المُمرَّر
  /// من المستدعي (عشان القابلية للاختبار — لا Random داخلي هنا).
  int randomSlotCount(int Function(int max) nextInt) {
    if (minSlots == maxSlots) return minSlots;
    final range = maxSlots - minSlots + 1;
    return minSlots + nextInt(range);
  }
}

/// جدول الصعوبة الكامل للعبة. أي تعديل على منحنى الصعوبة (مثال: إضافة
/// وضع "خبير"، أو تعديل مدى القطع لوضع معيّن) يتم هنا فقط، بإضافة أو
/// تعديل صف واحد — بدون الحاجة لتعديل أي منطق إجرائي في مكان آخر.
const Map<Difficulty, DifficultyTier> kDifficultyTiers = {
  Difficulty.easy: DifficultyTier(
    minSlots: 4,
    maxSlots: 4,
    allowDuplicateColors: true,
  ),
  Difficulty.medium: DifficultyTier(
    minSlots: 5,
    maxSlots: 10,
    allowDuplicateColors: false,
  ),
  Difficulty.hard: DifficultyTier(
    minSlots: 7,
    maxSlots: 12,
    allowDuplicateColors: false,
  ),
};

/// القيمة الافتراضية لعدد القطع عند عدم وجود إعداد محفوظ لمستوى معيّن
/// (أول مرة يُفتح فيها هذا المستوى). تعتمد على رقم المستوى بشكل تصاعدي
/// بسيط، ومحدودة بمدى الصعوبة "الصعب" كحد أقصى مطلق للتطبيق بالكامل.
int defaultSlotsForLevel(int levelNumber) {
  final hardTier = kDifficultyTiers[Difficulty.hard]!;
  return (4 + (levelNumber % 8)).clamp(hardTier.minSlots, hardTier.maxSlots);
}
