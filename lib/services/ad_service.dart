import 'package:google_mobile_ads/google_mobile_ads.dart';

// ============================================================
// AdService - real AdMob rewarded video ads
//
// Uses Google's official TEST ad unit IDs. These show REAL
// video ads but generate NO real revenue. Perfect for testing.
// No AdMob account needed - the test IDs work for everyone.
//
// All operations are wrapped in try-catch so failures never
// crash the app. If ads fail, the earn screen falls back to
// a simulated ad.
// ============================================================

class AdService {
  static final AdService _instance = AdService._internal();
  factory AdService() => _instance;
  AdService._internal();

  RewardedAd? _rewardedAd;
  bool _isLoading = false;
  bool _initialized = false;

  // Google's official test ad unit ID for rewarded video
  static const String _testAdUnitId = 'ca-app-pub-3940256099942544/5224354917';

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
      loadAd();
    } catch (_) {
      // Non-fatal — app works without ads (simulated fallback)
    }
  }

  void loadAd() {
    if (_isLoading || _rewardedAd != null) return;
    _isLoading = true;

    try {
      RewardedAd.load(
        adUnitId: _testAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _rewardedAd = ad;
            _isLoading = false;
          },
          onAdFailedToLoad: (error) {
            _rewardedAd = null;
            _isLoading = false;
            Future.delayed(const Duration(seconds: 30), () => loadAd());
          },
        ),
      );
    } catch (_) {
      _isLoading = false;
    }
  }

  bool get isAdReady => _rewardedAd != null;

  Future<void> showRewardedAd({
    required Function(bool completed) onComplete,
  }) async {
    if (_rewardedAd == null) {
      loadAd();
      onComplete(false);
      return;
    }

    bool userEarnedReward = false;

    try {
      _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdShowedFullScreenContent: (ad) {},
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _rewardedAd = null;
          loadAd();
          onComplete(userEarnedReward);
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _rewardedAd = null;
          loadAd();
          onComplete(false);
        },
      );

      _rewardedAd!.show(
        onUserEarnedReward: (ad, reward) {
          userEarnedReward = true;
        },
      );
    } catch (_) {
      _rewardedAd = null;
      loadAd();
      onComplete(false);
    }
  }
}
