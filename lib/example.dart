import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class Example extends StatefulWidget {
  const Example({super.key});

  @override
  State<Example> createState() => _ExampleState();
}

class _ExampleState extends State<Example> {
  BannerAd? _bannerAd;
  bool _isAdLoaded=false;

  final String _adUnitId="ca-app-pub-8402977307103616/5445745828";

  @override
  void initState(){
    super.initState();
    _loadBannerAd();
  }

  void _loadBannerAd(){
    _bannerAd=
        BannerAd(
        size: AdSize.banner,
        adUnitId: _adUnitId,
        listener: BannerAdListener(
          onAdLoaded: (ad){
            setState(() {
              _isAdLoaded= true;
            });
          },
          onAdFailedToLoad: (ad,error){
            ad.dispose();
          }
        ),
        request: AdRequest()
        )..load();
  }

  @override
  void dispose(){
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: [],
      ),

        bottomNavigationBar: _isAdLoaded && _bannerAd !=null
            ? SizedBox(
            height: _bannerAd!.size.height.toDouble(),
            width: _bannerAd!.size.height.toDouble(),
            child: AdWidget(ad: _bannerAd!),
        )
              : SizedBox.shrink()


    );
  }
}
