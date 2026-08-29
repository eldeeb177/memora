/// يحوّل عدد الثواني الكلي إلى نص بصيغة `mm:ss`.
///
/// مثال: `formatDuration(75)` => `'01:15'`.
String formatDuration(int totalSeconds) {
  final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
