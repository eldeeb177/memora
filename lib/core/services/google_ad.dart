import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:test_app/core/services/audio_service.dart';

class AdService {
  final Ref _ref;
  RewardedAd? _rewardedAd;
  bool _isLoading = false;
  bool _isShowing = false;

  // عدّاد محاولات إعادة التحميل: نستخدمه لعمل backoff تصاعدي بدل الانتظار
  // 5 ثوانٍ ثابتة دائماً (ده كان بيتسبب أحياناً في إعلان مش جاهز لفترة
  // طويلة لو الشبكة ضعيفة).
  int _retryAttempt = 0;
  static const int _maxRetryDelaySeconds = 60;

  /// مهلة قصوى لكل محاولة تحميل إعلان. لو لم يُستدعَ أي من callbacks
  /// (نجاح أو فشل) SDK الإعلانات خلال هذه المدة — حالة نادرة لكن
  /// ممكنة على بعض المحاكيات/الشبكات الضعيفة، حيث يتعثر WebView
  /// الداخلي بصمت بدون استدعاء onAdFailedToLoad أصلاً — نعتبر
  /// المحاولة فاشلة يدوياً ونعيد جدولة محاولة جديدة، بدل الانتظار إلى
  /// ما لا نهاية.
  static const Duration _loadTimeout = Duration(seconds: 15);

  static bool _sdkInitialized = false;

  /// الـ Future الخاص بتهيئة الـ SDK، محفوظ هنا حتى يقدر أي AdService
  /// جديد (لو أُنشئ أكثر من نسخة لأي سبب) ينتظر نفس التهيئة الجارية
  /// بدل تشغيلها من جديد أو التسابق معها.
  static Future<void>? _sdkInitFuture;

  final String _rewardedAdUnitId = kDebugMode
      ? 'ca-app-pub-3940256099942544/5224354917'
      : 'YOUR_REAL_ADMOB_REWARDED_UNIT_ID';

  AdService(this._ref) {
    // لا نستدعي loadRewardedAd() مباشرة هنا: يجب أن ننتظر اكتمال
    // تهيئة الـ SDK أولاً (initializeSdk، المستدعاة من main() بدون
    // انتظار). طلب تحميل إعلان قبل اكتمال تهيئة الـ SDK هو سبب شائع
    // لتعثر/تجمد صامت في WebView الداخلي الخاص بعرض الإعلانات،
    // خصوصاً على بعض المحاكيات.
    _waitForSdkThenLoad();
  }

  bool get isAdReady => _rewardedAd != null;

  /// تهيئة الـ SDK لمرة واحدة فقط، بغض النظر عن عدد المرات التي
  /// تُستدعى فيها (سواء من main() أو من AdService نفسه).
  static Future<void> initializeSdk() async {
    if (kIsWeb) return;
    // لو التهيئة جارية بالفعل (أو اكتملت) من نداء سابق، ننتظر نفس
    // الـ Future بدل بدء تهيئة جديدة موازية.
    if (_sdkInitFuture != null) return _sdkInitFuture;

    _sdkInitFuture = () async {
      try {
        await MobileAds.instance.initialize();
        _sdkInitialized = true;
        debugPrint('MobileAds SDK initialized successfully.');
      } catch (e) {
        debugPrint('MobileAds SDK failed to initialize: $e');
      }
    }();

    return _sdkInitFuture;
  }

  Future<void> _waitForSdkThenLoad() async {
    if (kIsWeb) return;
    await initializeSdk();
    if (!_sdkInitialized) {
      return; // فشلت التهيئة نهائياً؛ لا فائدة من محاولة التحميل
    }
    loadRewardedAd();
  }

  /// تحميل الإعلان في الخلفية مسبقاً، بحيث يكون جاهزاً في أي وقت يحتاجه
  /// اللاعب (تلميح، إلخ) بدون أي انتظار ظاهر بواجهة المستخدم.
  void loadRewardedAd() {
    if (kIsWeb || _rewardedAd != null || _isLoading || !_sdkInitialized) return;

    _isLoading = true;
    var completed = false;

    // مهلة قصوى: لو مرّت بدون نداء أي callback من SDK، نعتبر المحاولة
    // فاشلة يدوياً ونعيد الجدولة، بدل ترك _isLoading عالقاً على true
    // للأبد (وهذا كان سيمنع أي محاولة تحميل لاحقة نهائياً).
    Future.delayed(_loadTimeout, () {
      if (completed) return;
      completed = true;
      _isLoading = false;
      debugPrint(
        'Rewarded ad load timed out after ${_loadTimeout.inSeconds}s.',
      );
      _scheduleRetry();
    });

    RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (completed) {
            // وصل بعد انتهاء المهلة بالفعل: تجاهل بأمان بدل استخدام
            // إعلان قد يتعارض مع محاولة إعادة تحميل بدأت بالفعل.
            ad.dispose();
            return;
          }
          completed = true;
          _rewardedAd = ad;
          _isLoading = false;
          _retryAttempt = 0; // نجاح: نصفّر عدّاد المحاولات
          debugPrint('Rewarded ad loaded and ready in background!');
        },
        onAdFailedToLoad: (error) {
          if (completed) return;
          completed = true;
          _rewardedAd = null;
          _isLoading = false;
          debugPrint('Failed to load rewarded ad: $error');
          _scheduleRetry();
        },
      ),
    );
  }

  /// إعادة محاولة التحميل صامتاً بالخلفية مع backoff تصاعدي (5s, 10s,
  /// 20s, ... حتى سقف 60s) بدل تأخير ثابت دائماً، عشان نتفادى الضغط
  /// على الشبكة لو فيه مشكلة مستمرة.
  void _scheduleRetry() {
    _retryAttempt++;
    final delaySeconds = (5 * (1 << (_retryAttempt - 1))).clamp(
      5,
      _maxRetryDelaySeconds,
    );
    Future.delayed(Duration(seconds: delaySeconds), loadRewardedAd);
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
        onAdShowedFullScreenContent: (ad) {
          // لحظة ظهور الإعلان فعلياً بملء الشاشة: نوقف الموسيقى مؤقتاً
          // مع الحفاظ على نقطة التوقف (pause وليس stop).
          _ref.read(audioServiceProvider).pauseMusicForAd();
        },
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _isShowing = false;
          loadRewardedAd(); // تجهيز إعلان جديد فوراً في الخلفية للمرة القادمة
          _ref.read(audioServiceProvider).resumeMusicAfterAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _isShowing = false;
          loadRewardedAd();
          _ref.read(audioServiceProvider).resumeMusicAfterAd();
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

final adServiceProvider = Provider<AdService>((ref) => AdService(ref));
