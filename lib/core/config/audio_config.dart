/// كل الثوابت والمسارات المتعلقة بالصوت في مكان واحد فقط.
///
/// منفصل عمداً عن GameConfig (الذي يبقى مسؤولاً عن الأصول البصرية
/// والأبعاد والألوان فقط)، حتى يبقى كل ما يخص نظام الصوت — من يستخدمه
/// AudioService فقط — مجمَّعاً في مكان واحد، بدل البحث في GameConfig
/// عن كل تعديل بسيط يخص الصوت مستقبلاً (مثلاً إضافة ملف tap جديد).
class AudioConfig {
  const AudioConfig._();

  static const String bgMusic = 'audio/music.mp3';

  static const List<String> tapSounds = [
    'audio/tap1.mp3',
    'audio/tap2.mp3',
    'audio/tap3.mp3',
    'audio/tap4.mp3',
  ];

  static const List<String> swapSounds = [
    'audio/swap1.mp3',
    'audio/swap2.mp3',
    'audio/swap3.mp3',
    'audio/swap4.mp3',
  ];

  static const List<String> winSounds = [
    'audio/win1.mp3',
    'audio/win2.mp3',
    'audio/win3.mp3',
  ];
}