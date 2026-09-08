/// إعدادات نظام "فتح الثيمات المؤقت" (Temporary Theme Unlock).
///
/// كل الأرقام القابلة للتجربة (A/B) في مكان واحد فقط، حتى تقدر تغيّرها
/// بسهولة بدون البحث عنها في كل الكود.
class ThemeUnlockConfig {
  const ThemeUnlockConfig._();

  /// المدة التي يبقى فيها الثيم "مفتوحاً" بعد مشاهدة إعلان لأجله.
  ///
  /// غيّر هذا الرقم فقط لتجربة مدة مختلفة (مثلاً Duration(days: 1)).
  static const Duration unlockDuration = Duration(days: 3);
}