// import 'package:finalplugifystoreshub/kiki.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:qwekshop/example.dart';
import 'package:qwekshop/pages/admin/costumer/Costumers.dart';

import 'Tiktok/hoem.dart';
import 'authentication/landing.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(

      debugShowCheckedModeBanner: false,

      home:Example(),
      // home: Text("You are owning"),
      // home: Costumers(),
      // home:  LoginOptionsScreen(),
    );
  }
}
