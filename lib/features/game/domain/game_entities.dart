enum Difficulty { easy, medium, hard }

/// معرّف منطقي مجرّد لقطعة/لون داخل اللعبة، بلا أي دلالة بصرية.
///
/// عمداً هو مجرد غلاف رفيع حول `int` وليس enum بأسماء مثل `c0`..`c16`.
/// السبب: العلاقة بين "هوية القطعة في منطق المطابقة" و"شكلها في الثيم
/// الحالي" ليست علاقة واحد لواحد ثابتة — هي قرار عرض (presentation)
/// يخص كل ثيم على حدة، ويجب أن يُعبَّر عنه صراحة (انظر
/// `ItemThemeModel.assetPathFor` و`ThemeCoverage`)، لا أن يُفترض ضمنياً
/// عبر تطابق ترقيم الـ enum مع ترقيم ملفات الصور.
///
/// بمعنى آخر: منطق المطابقة (matching logic) لا يجب أن "يعرف" أي شيء
/// عن كيف تبدو القطعة، فقط أنها القطعة رقم كذا. هذا ما يوفره [PieceId].
class PieceId {
  final int value;
  const PieceId(this.value);

  @override
  bool operator ==(Object other) => other is PieceId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'PieceId($value)';
}

/// أعلى قيمة [PieceId] معروفة للعبة بأكملها (0 حتى هذا الرقم شاملاً).
/// أي ثيم جديد يجب أن يوفّر صورة لكل قيمة من 0 إلى هذا الرقم كحد أقصى؛
/// راجع `ThemeCoverage` في `item_theme_model.dart` للتحقق الآلي من هذا.
const int kMaxKnownPieceId = 11;

/// ملاحظة: `final` لا `const` عمداً. تعبير الـ for-loop collection
/// (`[for (...) PieceId(i)]`) غير مقبول كـ `const` من محلل Dart رغم أن
/// `PieceId` نفسه const constructor — القيد هنا في المُقيِّم الثابت
/// (constant evaluator) للـ for-loop، لا في الكلاس. بما أن هذه القائمة
/// تُبنى مرة واحدة فقط عند تحميل التطبيق ولا تحتاج فعلياً لضمانات
/// compile-time، فـ `final` كافٍ ولا يوجد أي أثر عملي على الأداء.
final List<PieceId> kAllPieceIds = List.generate(
  kMaxKnownPieceId + 1,
  (i) => PieceId(i),
);

class Can {
  final String id;
  final PieceId piece;

  const Can({required this.id, required this.piece});

  Can copyWith({String? id, PieceId? piece}) {
    return Can(id: id ?? this.id, piece: piece ?? this.piece);
  }

  // مقارنة بالقيمة (value equality) وليس بالمرجع، حتى تعمل بشكل صحيح
  // مع ref.watch(provider.select(...)) في Riverpod: بدون هذا، أي نسخة
  // جديدة من Can (حتى بنفس id وpiece تماماً) تُعتبر "مختلفة"، فيُعاد
  // بناء أي widget يعتمد عليها حتى لو لم يتغيّر شيء منطقياً.
  @override
  bool operator ==(Object other) =>
      other is Can && other.id == id && other.piece == piece;

  @override
  int get hashCode => Object.hash(id, piece);
}

class GameLevel {
  final int levelNumber;
  final int slotCount;
  final List<Can> secretSequence;

  const GameLevel({
    required this.levelNumber,
    required this.slotCount,
    required this.secretSequence,
  });

  GameLevel copyWith({
    int? levelNumber,
    int? slotCount,
    List<Can>? secretSequence,
  }) {
    return GameLevel(
      levelNumber: levelNumber ?? this.levelNumber,
      slotCount: slotCount ?? this.slotCount,
      secretSequence: secretSequence ?? this.secretSequence,
    );
  }
}

class GameState {
  final GameLevel currentLevel;
  final List<Can> playerRow;
  final List<List<Can>> moveHistory;
  final Difficulty difficulty;
  final int movesCount;
  final int? selectedCanIndex;
  final int currentSlots; // لحفظ عدد القطع عند الانتقال بين المستويات
  final int elapsedSeconds; // الوقت المنقضي منذ بداية المستوى الحالي (يُستخدم بالمستوى الصعب فقط)

  const GameState({
    required this.currentLevel,
    required this.playerRow,
    this.moveHistory = const [],
    required this.difficulty,
    required this.currentSlots,
    this.movesCount = 0,
    this.selectedCanIndex,
    this.elapsedSeconds = 0,
  });

  /// عدد التطابقات الصحيحة بين ترتيب اللاعب والتسلسل السري.
  int get correctMatches {
    int matches = 0;
    for (int i = 0; i < playerRow.length; i++) {
      if (playerRow[i].piece == currentLevel.secretSequence[i].piece) {
        matches++;
      }
    }
    return matches;
  }

  bool get isLevelComplete => correctMatches == currentLevel.slotCount;

  /// نسخة جديدة من الحالة مع تحديث الحقول المُمرَّرة فقط.
  ///
  /// ملاحظة: [selectedCanIndex] يُصفَّر افتراضياً عند عدم تمرير قيمة جديدة
  /// صراحة (استخدم [keepSelectedCanIndex] للاحتفاظ بالقيمة الحالية).
  GameState copyWith({
    GameLevel? currentLevel,
    List<Can>? playerRow,
    List<List<Can>>? moveHistory,
    Difficulty? difficulty,
    int? currentSlots,
    int? movesCount,
    int? selectedCanIndex,
    bool keepSelectedCanIndex = false,
    int? elapsedSeconds,
  }) {
    return GameState(
      currentLevel: currentLevel ?? this.currentLevel,
      playerRow: playerRow ?? this.playerRow,
      moveHistory: moveHistory ?? this.moveHistory,
      difficulty: difficulty ?? this.difficulty,
      currentSlots: currentSlots ?? this.currentSlots,
      movesCount: movesCount ?? this.movesCount,
      selectedCanIndex: selectedCanIndex ??
          (keepSelectedCanIndex ? this.selectedCanIndex : null),
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
    );
  }
}