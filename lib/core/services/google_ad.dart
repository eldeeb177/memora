import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  RewardedAd? _rewardedAd;
  bool _isLoading = false;
  bool _isShowing = false;

  // عدّاد محاولات إعادة التحميل: نستخدمه لعمل backoff تصاعدي بدل الانتظار
  // 5 ثوانٍ ثابتة دائماً (ده كان بيتسبب أحياناً في إعلان مش جاهز لفترة
  // طويلة لو الشبكة ضعيفة).
  int _retryAttempt = 0;
  static const int _maxRetryDelaySeconds = 60;

  static bool _sdkInitialized = false;

  final String _rewardedAdUnitId = kDebugMode
      ? 'ca-app-pub-3940256099942544/5224354917'
      : 'YOUR_REAL_ADMOB_REWARDED_UNIT_ID';

  AdService() {
    loadRewardedAd();
  }

  bool get isAdReady => _rewardedAd != null;

  /// تهيئة الـ SDK لمرة واحدة في main()
  static Future<void> initializeSdk() async {
    if (_sdkInitialized) return;
    try {
      await MobileAds.instance.initialize();
      _sdkInitialized = true;
      debugPrint('MobileAds SDK initialized successfully.');
    } catch (e) {
      debugPrint('MobileAds SDK failed to initialize: $e');
    }
  }

  /// تحميل الإعلان في الخلفية مسبقاً، بحيث يكون جاهزاً في أي وقت يحتاجه
  /// اللاعب (تلميح، إلخ) بدون أي انتظار ظاهر بواجهة المستخدم.
  void loadRewardedAd() {
    if (kIsWeb || _rewardedAd != null || _isLoading) return;

    _isLoading = true;

    RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isLoading = false;
          _retryAttempt = 0; // نجاح: نصفّر عدّاد المحاولات
          debugPrint('Rewarded ad loaded and ready in background!');
        },
        onAdFailedToLoad: (error) {
          _rewardedAd = null;
          _isLoading = false;
          debugPrint('Failed to load rewarded ad: $error');

          // إعادة محاولة التحميل صامتاً بالخلفية مع backoff تصاعدي
          // (5s, 10s, 20s, ... حتى سقف 60s) بدل تأخير ثابت دايماً، عشان
          // نتفادى الضغط على الشبكة لو فيه مشكلة مستمرة.
          _retryAttempt++;
          final delaySeconds = (5 * (1 << (_retryAttempt - 1)))
              .clamp(5, _maxRetryDelaySeconds);
          Future.delayed(Duration(seconds: delaySeconds), loadRewardedAd);
        },
      ),
    );
  }

  /// عرض الإعلان مباشرة عند الضغط.
  ///
  /// [onRewardEarned] يُستدعى فقط عند إتمام مشاهدة الإعلان فعلياً ونيل
  /// المكافأة. [onAdNotReady] اختياري ويُستدعى فوراً لو الإعلان غير جاهز
  /// بعد (بدل ما "لا يحدث شيء" بصمت كما كان سابقاً) — يسمح للواجهة بعرض
  /// رسالة للمستخدم، مع ضمان أن محاولة تحميل جديدة تبدأ بالخلفية فوراً.
  void showRewardedAd({
    required VoidCallback onRewardEarned,
    VoidCallback? onAdNotReady,
  }) {
    if (_isShowing) return; // منع الضغط المكرر

    if (_rewardedAd != null) {
      _isShowing = true;
      final adToShow = _rewardedAd!;
      _rewardedAd = null; // نفرّغ المرجع فوراً؛ الإعلان القادم له نسخة جديدة

      adToShow.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _isShowing = false;
          loadRewardedAd(); // تجهيز إعلان جديد فوراً في الخلفية للمرة القادمة
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _isShowing = false;
          loadRewardedAd();
        },
      );

      adToShow.show(
        onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
          onRewardEarned();
        },
      );
    } else {
      // الإعلان غير جاهز: نُعلم الواجهة بدل الصمت، ونضمن أن هناك محاولة
      // تحميل جارية بالخلفية (loadRewardedAd خارج فوراً لو مفيش تحميل شغال).
      onAdNotReady?.call();
      loadRewardedAd();
    }
  }
}

final adServiceProvider = Provider<AdService>((ref) => AdService());
