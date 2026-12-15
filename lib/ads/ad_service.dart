import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart'
    show kIsWeb, debugPrint, ValueNotifier;
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_ids.dart';

/// Starts the Google Mobile Ads SDK and manages the occasional full-screen
/// (interstitial) ad.
///
/// Ads only run on Android and iOS. On web/desktop builds, and in widget
/// tests (where [init] is never called), [ready] stays false and every
/// ad widget quietly renders nothing.
class AdService {
  AdService._();

  /// Flips to true once the SDK is ready. Ad widgets listen to this, so a
  /// banner appears as soon as ads can be shown, without a restart.
  static final ValueNotifier<bool> ready = ValueNotifier(false);
  static bool get enabled => ready.value;

  /// Minimum gap between two full-screen ads. Google's guidance is to show
  /// interstitials sparingly, at natural pauses, so we keep this generous.
  static const interstitialCooldown = Duration(minutes: 5);

  /// No full-screen ad until the user has had the app open this long, so
  /// nobody gets an ad right as they open the app.
  static const _graceAfterLaunch = Duration(minutes: 2);

  static InterstitialAd? _interstitial;
  static bool _loadingInterstitial = false;
  static late DateTime _lastInterstitialAt;

  static bool get _supportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Call once from main(). Asks for ad consent where the law requires it
  /// (EU/UK/Switzerland, via Google's consent form), then starts the SDK.
  /// Never throws: if anything fails, the app simply runs without ads.
  static Future<void> init() async {
    if (!_supportedPlatform) return;
    try {
      await _gatherConsent();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      // Count the grace period as if an ad had just been shown.
      _lastInterstitialAt =
          DateTime.now().subtract(interstitialCooldown - _graceAfterLaunch);
      ready.value = true;
      _loadInterstitial();
    } catch (e) {
      debugPrint('Ads disabled: $e');
    }
  }

  static Future<void> _gatherConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((formError) {
          if (formError != null) debugPrint('Consent form: ${formError.message}');
          if (!done.isCompleted) done.complete();
        });
      },
      (error) {
        debugPrint('Consent info: ${error.message}');
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  /// True when the user is in a region where an "ad privacy" settings
  /// entry point must be offered (Google requires one for EU/UK users).
  static Future<bool> privacyOptionsRequired() async {
    if (!_supportedPlatform) return false;
    try {
      return await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  /// Re-opens Google's consent form so the user can change their choice.
  static void showPrivacyOptions() {
    ConsentForm.showPrivacyOptionsForm((formError) {
      if (formError != null) debugPrint('Privacy options: ${formError.message}');
    });
  }

  static void _loadInterstitial() {
    if (!enabled || _interstitial != null || _loadingInterstitial) return;
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: AdIds.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          _interstitial = ad;
        },
        onAdFailedToLoad: (error) {
          _loadingInterstitial = false;
          debugPrint('Interstitial failed to load: ${error.message}');
        },
      ),
    );
  }

  /// Shows a full-screen ad if one is ready and the cooldown has passed.
  /// Only call this at a natural break (a task just finished, the user is
  /// moving to another part of the app), never while they are checking off
  /// a habit or typing.
  static void maybeShowInterstitial() {
    if (!enabled) return;
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    if (DateTime.now().difference(_lastInterstitialAt) < interstitialCooldown) {
      return;
    }
    _interstitial = null;
    _lastInterstitialAt = DateTime.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadInterstitial();
      },
    );
    ad.show();
  }
}
