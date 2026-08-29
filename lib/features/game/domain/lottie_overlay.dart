import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// يُنشئ OverlayEntry لعرض انيميشن Lottie ويُرجع المرجع لتنظيفه يدويًا عند الحاجة.
OverlayEntry? showLottieOnTop(BuildContext context, String assetPath) {
  final overlay = Navigator.of(context, rootNavigator: true).overlay;
  if (overlay == null) return null;

  OverlayEntry? entry;
  entry = OverlayEntry(
    builder: (context) => Positioned.fill(
      child: IgnorePointer(
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: Lottie.asset(
              assetPath,
              repeat: false,
              onLoaded: (composition) {
                Future.delayed(composition.duration, () {
                  if (entry != null && entry!.mounted) {
                    entry!.remove();
                    entry = null;
                  }
                });
              },
            ),
          ),
        ),
      ),
    ),
  );

  overlay.insert(entry!);
  return entry;
}

/// دالة مساعدة لإزالة الـ OverlayEntry بشكل آمن ومنع تسريب الذاكرة
void removeLottieOverlay(OverlayEntry? entry) {
  if (entry != null && entry.mounted) {
    entry.remove();
  }
}