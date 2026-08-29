enum Difficulty { easy, medium, hard }

/// تعريف الألوان/القطع يعتمد على الفهارس الرقمية المباشرة (0 - 16)
enum CanColor {
  c0, c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c12, c13, c14, c15, c16,
}

class Can {
  final String id;
  final CanColor color;

  const Can({required this.id, required this.color});

  Can copyWith({String? id, CanColor? color}) {
    return Can(id: id ?? this.id, color: color ?? this.color);
  }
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
      if (playerRow[i].color == currentLevel.secretSequence[i].color) {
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
