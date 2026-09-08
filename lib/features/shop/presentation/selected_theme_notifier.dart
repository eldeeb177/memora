import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/core/config/theme_unlock_config.dart';
import 'package:test_app/core/services/persistence_service.dart';
import '../domain/item_theme_model.dart';

class SelectedThemeNotifier extends Notifier<ItemThemeModel> {
  @override
  ItemThemeModel build() {
    final persistence = ref.read(persistenceServiceProvider);
    final themeId = persistence.selectedThemeId;
    final theme = getThemeById(themeId);

    // حارس أمان: لو انتهت صلاحية الثيم المحفوظ (مثلاً كان مفتوحاً وقت
    // الحفظ، ثم مرّت 3 أيام والتطبيق مغلق طوال الوقت)، نرجع تلقائياً
    // للثيم الافتراضي بدل عرض ثيم لم يعد اللاعب يملكه فعلياً.
    if (!persistence.isThemeUnlocked(theme.id)) {
      return defaultTheme;
    }
    return theme;
  }

  /// يبدّل الثيم المعروض حالياً دون أي تحقق أو تأثير على مدة الفتح.
  ///
  /// لا يقبل أي ثيم غير مفتوح فعلياً؛ حارس أمان داخلي (defense in
  /// depth). لاستخدام "افتح ثم فعّل" في خطوة واحدة (وهي الحالة
  /// الشائعة من المتجر أو زر التبديل)، استخدم [activateAndSelect].
  void setTheme(ItemThemeModel theme) {
    final persistence = ref.read(persistenceServiceProvider);
    if (!persistence.isThemeUnlocked(theme.id)) return;

    persistence.setSelectedThemeId(theme.id);
    state = theme;
  }

  /// يفتح [theme] إن لم يكن مفتوحاً بالفعل (بمدة كاملة جديدة)، ثم
  /// يفعّله فوراً كثيم معروض حالياً — بدون أي تجديد لمدة ثيم مفتوح
  /// أصلاً (القاعدة الموحّدة: راجع [PersistenceService.activateTheme]).
  ///
  /// هذه هي الدالة التي يجب أن تستدعيها كل واجهة (المتجر، زر التبديل
  /// العشوائي) بعد نجاح مشاهدة الإعلان — بدل استدعاء [setTheme] مباشرة.
  Future<void> activateAndSelect(ItemThemeModel theme) async {
    final persistence = ref.read(persistenceServiceProvider);
    await persistence.activateTheme(theme.id, ThemeUnlockConfig.unlockDuration);
    persistence.setSelectedThemeId(theme.id);
    state = theme;
  }
}

final selectedThemeProvider =
    NotifierProvider<SelectedThemeNotifier, ItemThemeModel>(
  SelectedThemeNotifier.new,
);