import 'package:flutter/material.dart';

class GameConfig {
  const GameConfig._();

  // --- مسارات الأيقونات الأساسية ---
  static String getIconAsset(String name) => 'assets/icons/$name';
  
  static String get confetti => 'assets/icons/Confetti.gif';

  static const String logo = 'assets/icons/logo.png';
  // --- شاشة البداية ---
  static const String startBackground = 'assets/start/start_bg.png';
  

  /// حساب عرض قطعة اللعب بناءً على عرض الشاشة وعدد العناصر في الصف
    static double getResponsiveCanWidth(BuildContext context, int itemsInRow) {
    final screenWidth = MediaQuery.of(context).size.width;
    final double calculatedWidth = (screenWidth / itemsInRow) * 0.80;
    return calculatedWidth.clamp(50.0, 65.0);
  }

  /// حساب الارتفاع المتناسب مع العرض
  static double getResponsiveCanHeight(double width) => width * 1.85;

  // تأثير التحديد عند اختيار عنصر (Highlight)
  static const Color highlightColor = Color(0xFFFFD700);
  static const double highlightBlurRadius = 20.0;
  static const double highlightSpreadRadius = 1.0;

  // إعدادات النصوص
  static const double scoreFontSize = 32.0;
}