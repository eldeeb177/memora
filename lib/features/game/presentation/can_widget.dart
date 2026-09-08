import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_app/features/shop/domain/item_theme_model.dart';
import '../../../core/config/game_config.dart';
import '../domain/game_entities.dart';
import 'game_notifier.dart';

/// عرض قطعة واحدة (علبة/جوهرة حسب الثيم) في شبكة اللعب.
///
/// [index] هو موضع هذه القطعة الثابت (لا يتغيّر لنفس القطعة طوال
/// حياتها)، وليس "هل أنا مختارة الآن؟" جاهزة كـ bool. الفرق مهم جداً
/// للأداء: لو استقبلنا isSelected كـ bool جاهز محسوب في الأب (كما كان
/// سابقاً)، فإن أي تغيير في *أي* جزء من GameState (وليس فقط
/// selectedCanIndex) يُعيد بناء الأب، وبالتالي كل القطع الاثنتي عشرة
/// تحته دفعة واحدة — حتى لو لم تتغيّر حالة الاختيار فعلياً لأغلبها.
///
/// بتمرير index فقط وقراءة المقارنة هنا داخلياً عبر
/// ref.watch(provider.select(...))، يقارن Riverpod النتيجة القديمة
/// بالجديدة *لكل قطعة على حدة*، فلا يُعاد بناء إلا القطعتين المتأثرتين
/// فعلياً (التي كانت مختارة سابقاً، والتي أصبحت مختارة الآن) بدل الـ12
/// كلها.
class CanWidget extends ConsumerStatefulWidget {
  final ItemThemeModel theme;
  final Can? can;       // مُستخدَم فقط لحالة isSmall (القطع المصغّرة/المرجعية)
  final int index;      // مُستخدَم فقط لحالة !isSmall (قطع اللعب الفعلية)
  final bool isDragged;
  final bool isSmall;
  final int itemsInRow;
  final bool isCorrect;
  final Duration showDuration;

  const CanWidget({
    super.key,
    required this.theme,
    this.can,
    this.index = -1,
    this.isDragged = false,
    this.isSmall = false,
    this.itemsInRow = 6,
    this.isCorrect = false,
    this.showDuration = const Duration(seconds: 1),
  }) : assert(
          (isSmall && can != null) || (!isSmall && index >= 0),
          'مرّر can لحالة isSmall، أو index لحالة !isSmall — وليس كليهما ولا أياً منهما.',
        );

  @override
  ConsumerState<CanWidget> createState() => _CanWidgetState();
}

class _CanWidgetState extends ConsumerState<CanWidget> {
  bool _showCheck = false;

  @override
  void initState() {
    super.initState();
    if (widget.isCorrect && !widget.isSmall) {
      _triggerCheckAnimation();
    }
  }

  @override
  void didUpdateWidget(covariant CanWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isSmall && widget.isCorrect && !oldWidget.isCorrect) {
      _triggerCheckAnimation();
    }
  }

  void _triggerCheckAnimation() {
    setState(() {
      _showCheck = true;
    });

    Future.delayed(widget.showDuration, () {
      if (mounted) {
        setState(() {
          _showCheck = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // القطعة المصغّرة (isSmall، تُستخدم في صف المرجع مثلاً) لا تُظهر
    // حالة "مختارة" أصلاً، فلا داعي لأي اشتراك في الحالة لها إطلاقاً.
    final bool isSelected = widget.isSmall
        ? false
        : ref.watch(
            gameProvider.select((s) => s.selectedCanIndex == widget.index),
          );
    final Can can = widget.isSmall
        ? widget.can!
        : ref.watch(gameProvider.select((s) => s.playerRow[widget.index]));

    final String assetPath = widget.theme.assetPathFor(can.piece);

    final double width = widget.isSmall
        ? 32.0
        : GameConfig.getResponsiveCanWidth(context, widget.itemsInRow);
    final double height =
        widget.isSmall ? 52.0 : GameConfig.getResponsiveCanHeight(width);

    return RepaintBoundary(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 50),
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(50),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: GameConfig.highlightColor.withValues(alpha: 1.0),
                    blurRadius: GameConfig.highlightBlurRadius,
                    spreadRadius: GameConfig.highlightSpreadRadius,
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.asset(assetPath, fit: BoxFit.contain),
            if (!widget.isSmall)
              AnimatedOpacity(
                opacity: _showCheck ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.85),
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}