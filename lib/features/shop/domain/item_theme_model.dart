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

  /// جلب مسار الصورة ديناميكياً
  String getItemAssetPath(int index) => 'assets/$folderName/$index.png';
}

// 1. ثيم العلب الزجاجية
const defaultTheme = ItemThemeModel(
  id: 'cans',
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