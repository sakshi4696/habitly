import 'dart:io' show Platform;

/// All AdMob IDs in one place.
///
/// These are Google's official TEST IDs. They always serve "Test Ad"
/// creatives and are safe to tap while developing. Never click real ads on
/// your own app: AdMob can suspend the account for invalid clicks.
///
/// BEFORE RELEASING, replace them with your own IDs from
/// https://apps.admob.com (Apps > Habitly > Ad units):
///   1. androidBanner / androidInterstitial below.
///   2. iosBanner / iosInterstitial below (only if you ship on iOS).
///   3. The App ID (the one with "~") lives in two native files, not here:
///        android/app/src/main/AndroidManifest.xml  (com.google.android.gms.ads.APPLICATION_ID)
///        ios/Runner/Info.plist                     (GADApplicationIdentifier)
class AdIds {
  // ---- Android ----------------------------------------------------------
  static const androidBanner = 'ca-app-pub-3940256099942544/9214589741';
  static const androidInterstitial = 'ca-app-pub-3940256099942544/1033173712';

  // ---- iOS --------------------------------------------------------------
  static const iosBanner = 'ca-app-pub-3940256099942544/2435281174';
  static const iosInterstitial = 'ca-app-pub-3940256099942544/4411468910';

  static String get banner => Platform.isIOS ? iosBanner : androidBanner;
  static String get interstitial =>
      Platform.isIOS ? iosInterstitial : androidInterstitial;
}
