import 'package:barcodetosheet/common/constants.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// BOC: Banner Ads
/// PURPOSE: To display banner ads in the app
/// BY: Anurag Chauhan ON 19-04-2024
/// TASK ID: 148845
class BannerAds extends StatefulWidget {
  const BannerAds({Key? key}) : super(key: key);

  @override
  State<BannerAds> createState() => _BannerAdsState();
}

class _BannerAdsState extends State<BannerAds> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;
  bool _hasError = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeAds();
  }

  Future<void> _initializeAds() async {
    try {
      if (!_isInitialized) {
        await MobileAds.instance.initialize();
        _isInitialized = true;
      }
      await _loadAd();
    } catch (e, stackTrace) {
      print('Failed to initialize Mobile Ads: $e\n$stackTrace');
      if (mounted) {
        setState(() => _hasError = true);
      }
    }
  }

  Future<void> _loadAd() async {
    if (_bannerAd != null) {
      await _bannerAd!.dispose();
      _bannerAd = null;
    }

    try {
      final BannerAd bannerAd = BannerAd(
        adUnitId: kBannerAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (mounted) {
              setState(() {
                _bannerAd = ad as BannerAd;
                _isAdLoaded = true;
                _hasError = false;
              });
            }
          },
          onAdFailedToLoad: (ad, error) {
            print('Banner ad failed to load: $error');
            ad.dispose();
            if (mounted) {
              setState(() {
                _bannerAd = null;
                _hasError = true;
              });
            }
          },
          onAdOpened: (ad) => print('Ad opened'),
          onAdClosed: (ad) => print('Ad closed'),
        ),
      );

      await bannerAd.load();
    } catch (e, stackTrace) {
      print('Error loading banner ad: $e\n$stackTrace');
      if (mounted) {
        setState(() {
          _hasError = true;
          _isAdLoaded = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError || !_isInitialized) {
      return const SizedBox.shrink();
    }

    if (!_isAdLoaded || _bannerAd == null) {
      return Container(
        height: 50,
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Container(
      height: 50,
      child: AdWidget(ad: _bannerAd!),
    );
  }
}
