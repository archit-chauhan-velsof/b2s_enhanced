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

      // BOC: Check minimum version for Phase 3 security
      // BY: Claude Code on 28-12-2025
      // First check app_config for minimum_version_code (Phase 3 force update)
      final appConfigSnapshot = await FirebaseDatabase.instance.ref('app_config').get();
      if (appConfigSnapshot.value != null) {
        final appConfig = Map<String, dynamic>.from(appConfigSnapshot.value as Map);
        final minimumVersionCode = appConfig['minimum_version_code'] as int?;

        if (minimumVersionCode != null && kAppVersionCode < minimumVersionCode) {
          // App is below minimum required version - must update
          final updateMessage = appConfig['update_message'] as String? ??
              'A critical security update is available. Please update to continue using the app.';
          await showForceUpdateDialog(context, message: updateMessage);
          return; // Don't proceed to home screen
        }
      }
      // EOC: Check minimum version

      // Original force update check (for specific version targeting)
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