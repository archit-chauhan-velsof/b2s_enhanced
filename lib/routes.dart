import 'package:barcodetosheet/model/enterprise_login.dart';
import 'package:barcodetosheet/screen/common/settings.dart';
import 'package:barcodetosheet/screen/common/store.dart';
import 'package:barcodetosheet/screen/enterprise/enterprise_setup.dart';
import 'package:barcodetosheet/screen/enterprise/login.dart';
import 'package:barcodetosheet/screen/enterprise/forgot_password_screen.dart';
import 'package:barcodetosheet/screen/enterprise/reset_password_screen.dart';
import 'package:barcodetosheet/screen/home/home_screen.dart';
import 'package:barcodetosheet/screen/pro/import_csv_excel.dart';
import 'package:barcodetosheet/screen/pro/inventory_sheets_grid.dart';
import 'package:barcodetosheet/screen/splash_screen.dart';
import 'package:barcodetosheet/screen/standard/sheets_grid.dart';
import 'package:barcodetosheet/screen/exported_files_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'debugDatabaseViewer.dart';

/// BOC: Routes Class to preform Navigation in Application.
/// PURPOSE: to preform Navigation in Application.
/// BY: Anurag Chauhan on 16-04-2024
/// TASK ID: 148845

class Routes {
  static Route<dynamic>? generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case SplashScreen.route:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case HomeScreen.route:
        if (settings.arguments is int) {
          return MaterialPageRoute(
            settings: RouteSettings(name: HomeScreen.route),
            builder: (_) => HomeScreen(index: settings.arguments as int),
          );
        }
        return MaterialPageRoute(
          settings: RouteSettings(name: HomeScreen.route),
          builder: (_) => HomeScreen(),
        );
      case SheetsGridScreen.route:
        return MaterialPageRoute(builder: (_) => const SheetsGridScreen());
      case InventorySheetsGridScreen.route:
        return MaterialPageRoute(builder: (_) => const InventorySheetsGridScreen());
      case SettingsPage.route:
        return MaterialPageRoute(builder: (_) => SettingsPage());
      case ImportExcelCSVFile.route:
        if(settings.arguments is String){
          return MaterialPageRoute(
            settings: RouteSettings(name: ImportExcelCSVFile.route),
            builder: (_) => ImportExcelCSVFile(module: settings.arguments as String),
          );
        }
        return MaterialPageRoute(builder: (_) => ImportExcelCSVFile());
      case Store.route:
        return MaterialPageRoute(builder: (_) => Store());
      case EnterpriseSetup.route:
        return MaterialPageRoute(builder: (_) => const EnterpriseSetup());
      case LoginScreen.route:
        if(settings.arguments is EnterpriseLogin){
          return MaterialPageRoute(
            settings: RouteSettings(name: LoginScreen.route),
            builder: (_) => LoginScreen(enterpriseLogin: settings.arguments as EnterpriseLogin),
          );
        }
        return MaterialPageRoute(
          settings: RouteSettings(name: LoginScreen.route),
          builder: (_) => LoginScreen(),
        );
      case ExportedFilesScreen.routeName:
        return MaterialPageRoute(builder: (_) => const ExportedFilesScreen());
      // BOC: Forgot Password Routes - Added by Claude Code on 28-12-2025
      case ForgotPasswordScreen.route:
        return MaterialPageRoute(
          settings: RouteSettings(name: ForgotPasswordScreen.route),
          builder: (_) => const ForgotPasswordScreen(),
        );
      case ResetPasswordScreen.route:
        if (settings.arguments is String) {
          return MaterialPageRoute(
            settings: RouteSettings(name: ResetPasswordScreen.route),
            builder: (_) => ResetPasswordScreen(email: settings.arguments as String),
          );
        }
        return null;
      // EOC: Forgot Password Routes
      case "view_db":
        if (kDebugMode)
          return MaterialPageRoute(builder: (_) => const DebugDatabaseViewer());
    }
    return null;
  }
}

/// EOC