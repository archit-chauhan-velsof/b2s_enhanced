import 'package:barcodetosheet/provider/enterprise_sheets_list_provider.dart';
import 'package:barcodetosheet/provider/inventory_sheets_list_provider.dart';
import 'package:barcodetosheet/provider/in_app_billing_provider.dart';
import 'package:barcodetosheet/provider/sheets_list_provider.dart';
import 'package:barcodetosheet/provider/theme_provider.dart';
import 'package:barcodetosheet/provider/user_provider.dart';
import 'package:barcodetosheet/provider/export_provider.dart';
import 'package:barcodetosheet/routes.dart';
import 'package:barcodetosheet/screen/splash_screen.dart';
import 'package:barcodetosheet/helper/firebase_session_helper.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  // BOC: Initialize Firebase Anonymous Auth for security (Phase 2)
  // This creates an auth.uid that security rules can use to verify sessions
  // BY: Claude Code on 28-12-2025
  await FirebaseSessionHelper().initializeAnonymousAuth();
  // EOC: Initialize Firebase Anonymous Auth
  if(kDebugMode) {
    MobileAds.instance.initialize().then((InitializationStatus status) async {
      RequestConfiguration configuration = RequestConfiguration(
        testDeviceIds: <String>["C1A191B26BEFCB35F65C7359EA5DD8C2"],
      );
      await MobileAds.instance.updateRequestConfiguration(configuration);
      runApp(const MyApp());
    }
    );
  }
  else{
    await MobileAds.instance.initialize();
    await SentryFlutter.init(
      (options) {
        options.dsn = 'https://99167fc5d0da44e497327a054bf605c9@sentry.veldev.com//17';
        options.tracesSampleRate = 1.0;
      },
      appRunner: () => runApp(const MyApp()),
    );
  }
}

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    // BOC: Fix for duplicate ThemeNotifier instantiation
    // PURPOSE: Remove duplicate provider - ThemeNotifier was created twice causing memory waste
    // BY: Claude Code on 29-12-2025
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<InAppBillingProvider>(
          create: (_) => InAppBillingProvider(),
        ),
        ChangeNotifierProvider<ThemeNotifier>(
          create: (_) => ThemeNotifier(),
        ),
        ChangeNotifierProvider<SheetsListProvider>(
          create: (_) => SheetsListProvider(),
        ),
        ChangeNotifierProvider<InventorySheetsListProvider>(
          create: (_) => InventorySheetsListProvider(),
        ),
        ChangeNotifierProvider<UsersProvider>(
          create: (_) => UsersProvider(),
        ),
        ChangeNotifierProvider<EnterpriseSheetsListProvider>(
          create: (_) => EnterpriseSheetsListProvider(),
        ),
        ChangeNotifierProvider<ExportProvider>(
          create: (_) => ExportProvider(),
        ),
      ],
      // Use Consumer to access ThemeNotifier from the MultiProvider above
      child: Consumer<ThemeNotifier>(
        builder: (context, themeNotifier, _) {
          return MaterialApp(
            title: 'Barcode To Sheet',
            debugShowCheckedModeBanner: false,
            theme: themeNotifier.getTheme(),
            darkTheme: ThemeData.dark(),
            themeMode: themeNotifier.getThemeMode(),
            initialRoute: SplashScreen.route,
            onGenerateRoute: Routes.generateRoute,
          );
        },
      ),
    );
    // EOC: Fix for duplicate ThemeNotifier
  }
}
