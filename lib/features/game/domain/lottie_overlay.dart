import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

void showLottieOnTop(BuildContext context, String assetPath) {
  // استخدام rootNavigator لتضمين التأثير في الشاشة العلوية المطلقة
  final overlay = Navigator.of(context, rootNavigator: true).overlay;
  if (overlay == null) return;

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => Positioned.fill(
      child: IgnorePointer( // لمنع حجب اللمسات عن الـ Dialog
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: Lottie.asset(
              assetPath,
              repeat: false,
              onLoaded: (composition) {
                // إزالة التأثير تلقائياً بعد انتهاء مدة الانيميشن
                Future.delayed(composition.duration, () {
                  if (entry.mounted) {
                    entry.remove();
                  }
                });
              },
            ),
          ),
        ),
      ),
    ),
  );

  overlay.insert(entry);
}