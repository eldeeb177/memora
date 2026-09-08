import 'dart:async';
import 'package:flutter/material.dart';

/// مقبض بيمثل عرض الكونفيتي الحالي، بيسمح بإلغاؤه فورًا
/// قبل ما وقته الطبيعي يخلص.
class ConfettiHandle {
  ConfettiHandle._(this._entry, this._timer);

  final OverlayEntry? _entry;
  final Timer? _timer;

  void dispose() {
    _timer?.cancel();
    if (_entry != null && _entry.mounted) {
      _entry.remove();
    }
  }
}

Future<ConfettiHandle> showLottieOnTop(
  BuildContext context,
  String assetPath, {
  Duration duration = const Duration(seconds: 2),
}) async {
  final overlay = Navigator.of(context, rootNavigator: true).overlay;
  if (overlay == null) {
    return ConfettiHandle._(null, null);
  }

  // الطريقة الصحيحة لمسح النسخة القديمة والبدء من فريم صفر فعليًا
  await AssetImage(assetPath).evict();

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Positioned.fill(
      child: IgnorePointer(
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: Image.asset(
              assetPath,
              gaplessPlayback: true,
            ),
          ),
        ),
      ),
    ),
  );

  overlay.insert(entry);

  final timer = Timer(duration, () {
    if (entry.mounted) entry.remove();
  });

  return ConfettiHandle._(entry, timer);
}