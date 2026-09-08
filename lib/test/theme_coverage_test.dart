import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/features/game/domain/game_entities.dart';
import 'package:test_app/features/shop/domain/item_theme_model.dart';

/// هذا الاختبار هو التفعيل الفعلي لـ [ThemeCoverage]: بدونه، الكلاس
/// المُعرَّف في `item_theme_model.dart` مجرد أداة متاحة لكن غير
/// مُفعَّلة — لا شيء يمنع إضافة ثيم ناقص من الانضمام لـ [availableThemes]
/// بصمت. وجود هذا الاختبار يحوّل "التحقق من تغطية الثيمات" من فكرة
/// موثّقة إلى بوابة فعلية تفشل في CI عند أي انتهاك.
void main() {
  group('ThemeCoverage', () {
    test('كل ثيم في availableThemes يغطي عدد قطع صالح', () {
      for (final theme in availableThemes) {
        expect(
          ThemeCoverage.isComplete(theme),
          isTrue,
          reason:
              'الثيم "${theme.id}" لديه itemsCount=${theme.itemsCount} '
              'غير صالح (يجب أن يكون بين 1 و ${kMaxKnownPieceId + 1})',
        );
      }
    });

    test('كل الثيمات المتاحة متجانسة من حيث عدد القطع', () {
      // هذا الفحص تحذيري بطبيعته: عدم التجانس ليس خطأً بالضرورة، لكنه
      // غالباً إشارة لثيم أُضيف بعدد صور أقل بدون قصد. لو أضفت ثيماً
      // بعدد قطع مختلف عمداً، حدّث هذا الاختبار ليعكس ذلك صراحة بدل
      // حذفه بصمت.
      expect(
        ThemeCoverage.allThemesHaveSameCoverage(availableThemes),
        isTrue,
        reason: 'أحد الثيمات لديه itemsCount مختلف عن البقية — '
            'راجع القائمة وتأكد أن هذا مقصود.',
      );
    });

    test('expectedPieces يولّد بالضبط itemsCount من القطع لكل ثيم', () {
      for (final theme in availableThemes) {
        final pieces = ThemeCoverage.expectedPieces(theme);
        expect(pieces.length, theme.itemsCount);
        expect(pieces.toSet().length, pieces.length,
            reason: 'لا يجب أن يتكرر أي PieceId داخل قائمة القطع المتوقعة');
      }
    });

    test('assetPathFor يعطي مساراً مختلفاً لكل ثيم لنفس القطعة', () {
      // تأكيد أن العلاقة بين PieceId ومسار الصورة قرار عرض خاص بكل ثيم
      // على حدة، لا علاقة ثابتة عالمياً.
      const piece = PieceId(0);
      final paths = availableThemes.map((t) => t.assetPathFor(piece)).toSet();
      expect(paths.length, availableThemes.length,
          reason: 'كل ثيم يجب أن يوفّر مسار صورة مختلفاً لنفس PieceId');
    });
  });
}
