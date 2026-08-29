import 'package:flutter/material.dart';

class GameConfig {
  const GameConfig._();

  // --- مسارات الأيقونات الأساسية ---
  static String getIconAsset(String name) => 'assets/icons/$name';
  
static String get confetti => 'assets/icons/confetti.lottie';
  // --- ثيم العلب الزجاجية (Cans Theme) ---
  static const String cansBg = 'assets/cans/bg.png';
  static String getCanAsset(int index) => 'assets/cans/$index.png';

  // --- ثيم الأحجار الكريمة (Gems Theme) ---
  static const String gemsBg = 'assets/gems/bg.png';
  static String getGemAsset(int index) => 'assets/gems/$index.png';

  static const String logo = 'assets/icons/logo.png';
  // --- شاشة البداية ---
  static const String startBackground = 'assets/start/start_bg.png';
  // الصوت
  static const String bgMusic = 'audio/music.ogg';

  static const List<String> tapSounds = [
    'audio/tap1.wav',
    'audio/tap2.wav',
    'audio/tap3.wav',
    'audio/tap4.wav',
  ];

  static const List<String> swapSounds = [
    'audio/swap1.wav',
    'audio/swap2.wav',
    'audio/swap3.wav',
    'audio/swap4.wav',
  ];

  static const List<String> winSounds = [
    'audio/win1.wav',
    'audio/win2.wav',
    'audio/win3.wav',
  ];

  // --- الأحجام الديناميكية والتكيفية (Responsive Layout) ---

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
