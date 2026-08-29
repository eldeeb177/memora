import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/game_config.dart';
import '../../shop/presentation/selected_theme_notifier.dart';
import '../domain/game_entities.dart';

class CanWidget extends ConsumerStatefulWidget {
  final Can can;
  final bool isSelected;
  final bool isDragged;
  final bool isSmall;
  final int itemsInRow;
  final bool isCorrect;
  final Duration showDuration;

  const CanWidget({
    super.key,
    required this.can,
    this.isSelected = false,
    this.isDragged = false,
    this.isSmall = false,
    this.itemsInRow = 6,
    this.isCorrect = false,
    this.showDuration = const Duration(seconds: 1),
  });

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
    final selectedTheme = ref.watch(selectedThemeProvider);
    final String assetPath = selectedTheme.getItemAssetPath(widget.can.color.index);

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
          boxShadow: widget.isSelected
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