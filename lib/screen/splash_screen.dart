import 'dart:convert';

import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/common/constants.dart';
import 'package:barcodetosheet/provider/in_app_billing_provider.dart';
import 'package:barcodetosheet/provider/sheets_list_provider.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'home/home_screen.dart';

/// BOC: Splash Screen
/// PURPOSE: To get the status of the In App Billing when app gets open.
/// BY: Anurag Chauhan ON 19-04-2024
/// TASK ID: 148845
/// TODO: Update the Code according pub/sub in app product purchase status.
class SplashScreen extends StatefulWidget {
  static const route = 'splash_screen';
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsFlutterBinding.ensureInitialized();
    FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();
    flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    SheetsListProvider();
    loadAd();
    InAppBillingProvider().getProducts();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await checkForceUpdate();
      Navigator.pushReplacementNamed(context, HomeScreen.route);
    });
  }

  Future<void> checkForceUpdate() async {
    try {
       if(!(await connectedToInternet())){
        return;
       }
      Map<String, dynamic> forceUpdate;
      forceUpdate = await FirebaseDatabase.instance.ref('force_update').get().then((DataSnapshot snapshot) {
        if (snapshot.value != null) {
          final data = jsonEncode(snapshot.value);
          print(data);
          return jsonDecode(data);
        }
        return {};
      });
      if (forceUpdate.isNotEmpty && forceUpdate['to_update'] == true && forceUpdate['app_version'] == kAppVersion) {
        await showForceUpdateDialog(context);
      }
    }
    catch (e, stackTrace) {
      print(e);
      Sentry.captureException(e, stackTrace: stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Image(
      fit: BoxFit.fill,
        image: AssetImage('assets/images/splash_screen.png')
    );
  }
}
/// EOC