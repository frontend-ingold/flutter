import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'app_state.dart';

/// Rewarded video ads ("watch an ad for coins").
///
/// These are Google's public TEST ad unit ids: safe to run, but they earn
/// nothing. Before release, create an AdMob account, then replace
/// [_rewardedUnit] and the APPLICATION_ID in AndroidManifest.xml.
class AdsService {
  static const _rewardedUnit = 'ca-app-pub-3940256099942544/5224354917';

  static RewardedAd? _ad;
  static bool _loading = false;
  static bool _started = false;

  static bool get ready => _ad != null;

  static Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      await MobileAds.instance.initialize();
      _load();
    } catch (_) {
      // Unsupported platform or no Google services: ads simply stay off.
    }
  }

  static void _load() {
    if (_loading || _ad != null) return;
    _loading = true;
    try {
      RewardedAd.load(
        adUnitId: _rewardedUnit,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _ad = ad;
            _loading = false;
          },
          onAdFailedToLoad: (_) => _loading = false,
        ),
      );
    } catch (_) {
      _loading = false;
    }
  }

  /// Shows an ad. Returns true if the player watched it and was paid.
  static Future<bool> watchForCoins() async {
    final ad = _ad;
    if (ad == null || appState.adsLeftToday <= 0) {
      _load();
      return false;
    }
    _ad = null;
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _load();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _load();
      },
    );
    try {
      await ad.show(onUserEarnedReward: (_, _) {
        earned = true;
        appState.claimAdReward();
      });
    } catch (_) {
      return false;
    }
    return earned;
  }
}
