import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/google_ad.dart';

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

/// يغلّف الشكل المتكرر لعرض إعلان مكافأة: اطلب المكافأة، تحقّق أن
/// الواجهة ما زالت "mounted" قبل تطبيق أي أثر جانبي، واعرض رسالة
/// موحّدة لو الإعلان غير جاهز.
///
/// قبل هذه الدالة، كان هذا الشكل بالضبط مكرراً حرفياً 3 مرات في
/// `game_screen.dart` (تراجع، تلميح، تبديل ثيم) بفروق طفيفة فقط في
/// الجسم الداخلي لـ [onReward]. أي استخدام رابع لإعلانات المكافأة
/// (مستقبلاً) يستدعي هذه الدالة بدل تكرار الشكل نفسه مرة أخرى.
void claimRewardOrShowAd(
  WidgetRef ref,
  BuildContext context, {
  required bool Function() isMounted,
  required VoidCallback onReward,
}) {
  ref.read(adServiceProvider).showRewardedAd(
        onRewardEarned: () {
          if (isMounted()) onReward();
        },
        onAdNotReady: () {
          if (isMounted()) showAdNotReadySnackBar(context);
        },
      );
}
