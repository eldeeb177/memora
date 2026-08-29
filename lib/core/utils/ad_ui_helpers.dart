import 'package:flutter/material.dart';

/// يعرض رسالة موحّدة عند عدم جاهزية الإعلان بعد.
///
/// موجودة هنا فقط عشان تتفادى تكرار نفس نص/مدة الـ [SnackBar] في كل مكان
/// بيستخدم [AdService.showRewardedAd].
void showAdNotReadySnackBar(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Ad is still loading, try again in a moment'),
      duration: Duration(seconds: 2),
    ),
  );
}
