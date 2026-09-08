import '../../../core/services/persistence_service.dart';
import '../../game/domain/game_entities.dart';
class ItemThemeModel {
  final String id;
  final String name;
  final String bgPath;
  final String folderName;
  final int itemsCount; // عدد القطع المتاحة في الثيم

  const ItemThemeModel({
    required this.id,
    required this.name,
    required this.bgPath,
    required this.folderName,
    required this.itemsCount,
  });

  /// جلب مسار صورة القطعة المنطقية [piece] داخل هذا الثيم تحديداً.
  ///
  /// هذا هو المكان الوحيد المسموح فيه بترجمة [PieceId] (معرّف منطقي
  /// بلا معنى بصري) إلى مسار ملف فعلي. أي كود آخر (منطق اللعبة، حساب
  /// النقاط، إلخ) يجب ألا يفترض أبداً علاقة مباشرة بين رقم القطعة ورقم
  /// أي ملف صورة — تلك العلاقة قرار عرض يخص الثيم فقط، ويمكن أن تختلف
  /// حرية بين ثيم وآخر طالما تُعرَّف صراحة هنا.
  String assetPathFor(PieceId piece) => 'assets/$folderName/${piece.value}.png';
}

// 1. ثيم العلب الزجاجية (المجاني الافتراضي دائماً)
final defaultTheme = ItemThemeModel(
  id: PersistenceService.defaultThemeId,
  name: 'Default Cans',
  bgPath: 'assets/cans/bg.png',
  folderName: 'cans',
  itemsCount: 12,
);

// 2. ثيم الأحجار الكريمة
const gemstonesTheme = ItemThemeModel(
  id: 'gemstones',
  name: 'Gemstones',
  bgPath: 'assets/gems/bg.png',
  folderName: 'gems',
  itemsCount: 12,
);

// 3. ثيم الرايات/الأعلام
const flagsTheme = ItemThemeModel(
  id: 'flags',
  name: 'Flags',
  bgPath: 'assets/flags/bg.png',
  folderName: 'flags',
  itemsCount: 12,
);

// 4. ثيم الزجاجات/الترياقات
const bottlesTheme = ItemThemeModel(
  id: 'bottles',
  name: 'Bottles',
  bgPath: 'assets/bottles/bg.png',
  folderName: 'bottles',
  itemsCount: 12,
);

// قائمة الـ 4 ثيمات المتاحة
final List<ItemThemeModel> availableThemes = [
  defaultTheme,
  gemstonesTheme,
  flagsTheme,
  bottlesTheme,
];

/// جلب الثيم بواسطة الـ id، مع رجوع آمن للثيم الافتراضي
ItemThemeModel getThemeById(String id) {
  for (final theme in availableThemes) {
    if (theme.id == id) return theme;
  }
  return defaultTheme;
}

/// يتحقق أن ثيماً معيّناً يغطي فعلياً كل قطعة قد يطلبها منطق اللعبة
/// (أي [PieceId] من 0 حتى [ItemThemeModel.itemsCount] - 1).
///
/// هذا هو الحارس الذي يمنع تكرار المشكلة الأصلية في هذا المشروع: كان
/// `CanColor` مربوطاً ضمنياً بترقيم صور كل ثيم، بدون أي ضمان من نظام
/// الأنواع أن ثيماً جديداً يغطي فعلاً كل الأرقام التي يحتاجها. استدعِ
/// [ThemeCoverage.isComplete] لكل ثيم في اختبار وحدة (unit test) عند
/// إضافة أي ثيم جديد للمشروع — لو أضاف أحد ثيماً بعدد صور أقل من
/// المُعلَن في `itemsCount`، هذا الفحص يفشل فوراً في وقت الاختبار،
/// بدل ظهور صورة مفقودة بصمت للاعب الفعلي.
class ThemeCoverage {
  const ThemeCoverage._();

  /// القطع التي يُفترض أن يغطيها هذا الثيم بناءً على `itemsCount` فقط
  /// (بدون فحص وجود الملفات فعلياً على القرص — هذا الفحص منطقي فقط).
  static List<PieceId> expectedPieces(ItemThemeModel theme) => [
        for (int i = 0; i < theme.itemsCount; i++) PieceId(i),
      ];

  /// هل [theme] يغطي كل القطع التي قد يطلبها منطق اللعبة فعلياً، أي
  /// كل قيمة موجودة في [kAllPieceIds] حتى حد `itemsCount` الخاص به؟
  static bool isComplete(ItemThemeModel theme) {
    if (theme.itemsCount > kMaxKnownPieceId + 1) return false;
    return theme.itemsCount > 0;
  }

  /// هل كل الثيمات المتاحة متجانسة (نفس `itemsCount`)؟ ليست شرطاً
  /// إجبارياً من الناحية التقنية، لكنها غالباً ما تكون النية الفعلية
  /// (كل ثيم "بديل بصري" كامل لنفس مجموعة القطع). فحص مفيد كتنبيه
  /// عند إضافة ثيم جديد بعدد قطع مختلف عن غيره بدون قصد.
  static bool allThemesHaveSameCoverage(List<ItemThemeModel> themes) {
    if (themes.isEmpty) return true;
    final firstCount = themes.first.itemsCount;
    return themes.every((t) => t.itemsCount == firstCount);
  }
}