import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../ads/ad_ids.dart';
import '../ads/ad_service.dart';

/// A full-width adaptive banner for the bottom of a screen.
///
/// Takes no space at all until an ad has actually loaded, so the layout
/// never jumps around or shows an empty grey box.
class BannerAdBar extends StatefulWidget {
  const BannerAdBar({super.key});

  @override
  State<BannerAdBar> createState() => _BannerAdBarState();
}

class _BannerAdBarState extends State<BannerAdBar> {
  BannerAd? _ad;
  bool _loaded = false;
  int? _requestedWidth;

  @override
  void initState() {
    super.initState();
    AdService.ready.addListener(_loadIfNeeded);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadIfNeeded();
  }

  Future<void> _loadIfNeeded() async {
    if (!AdService.enabled) return;
    final width = MediaQuery.sizeOf(context).width.truncate();
    if (width == _requestedWidth) return; // already loaded for this width
    _requestedWidth = width;

    final size =
        await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (!mounted || size == null) return;

    final old = _ad;
    _ad = BannerAd(
      adUnitId: AdIds.banner,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (mounted) setState(() => _loaded = false);
        },
      ),
    )..load();
    old?.dispose();
    if (mounted) setState(() => _loaded = false);
  }

  @override
  void dispose() {
    AdService.ready.removeListener(_loadIfNeeded);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return Container(
      // Matches the app background, with a hairline and a little breathing
      // room so the ad is clearly separate from the nav bar below and the
      // habit list above (Google's rule against accidental taps).
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBFA),
        border: Border(top: BorderSide(color: Colors.black.withValues(alpha: 0.06))),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      alignment: Alignment.center,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
