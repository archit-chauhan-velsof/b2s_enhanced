import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
/// BOC: Constants File
/// PURPOSE: To create constants used in this Application
/// BY: Anurag Chauhan ON 17-04-2024
/// TASK ID: 148845

// String Text Constants
String kAppType1 = 'Standard';
String kAppType2 = 'Pro';
String kAppType3 = 'Enterprise';

String kAppVersion = '5.6.0';
// BOC: Version code for numeric comparison in force update
// Increment this with each release. Used by Phase 3 security to force old apps to update.
// BY: Claude Code on 28-12-2025
int kAppVersionCode = 56;  // 5.6.0 = 56, 5.7.0 = 57, 6.0.0 = 60, etc.
// EOC

// Tooltip Constants
String kRemoveAds = 'Remove ADS';
String kAddSheet = 'Add Sheet';

// Ad ID
String kAdUnitId = Platform.isAndroid
    ? bool.fromEnvironment('dart.vm.product')
        ? 'ca-app-pub-1911099578602883/7377664254'
        : 'ca-app-pub-3940256099942544/6300978111' // Test ad unit ID for Android
    : bool.fromEnvironment('dart.vm.product')
        ? 'ca-app-pub-1911099578602883~7547454829'
        : 'ca-app-pub-3940256099942544/2934735716'; // Test ad unit ID for iOS

String kInterstitialAdUnitId = Platform.isAndroid
    ? bool.fromEnvironment('dart.vm.product')
        ? 'ca-app-pub-1911099578602883/1331130652'
        : 'ca-app-pub-3940256099942544/1033173712' // Test interstitial ad unit ID for Android
    : bool.fromEnvironment('dart.vm.product')
        ? 'ca-app-pub-5460504263613628/4610300295'
        : 'ca-app-pub-3940256099942544/4411468910'; // Test interstitial ad unit ID for iOS

String kBannerAdUnitId = Platform.isAndroid
    ? bool.fromEnvironment('dart.vm.product')
        ? 'ca-app-pub-1911099578602883/7377664254'
        : 'ca-app-pub-3940256099942544/6300978111' // Test banner ad unit ID for Android
    : bool.fromEnvironment('dart.vm.product')
        ? 'ca-app-pub-5460504263613628/8255576427'
        : 'ca-app-pub-3940256099942544/2934735716'; // Test banner ad unit ID for iOS

// Color Constants
const Color customPrimaryColor = Color(0xFF721632);

// Icon Constants
const kRemoveIcon = Icon(Icons.remove_circle, color: Colors.red);
const kCheckIcon = Icon(Icons.check_circle, color: Colors.green);

// Theme Data Constants
// Define different themes for each tab
List<ThemeData> kTabThemes = [
  ThemeData(
    useMaterial3: false,
    colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.red),
    //fontFamily: 'Roboto',
    appBarTheme: AppBarTheme(
      elevation: 0,
      color: customPrimaryColor,
      titleTextStyle: TextStyle(color: Colors.white, fontSize: 14.0),
      systemOverlayStyle: SystemUiOverlayStyle(statusBarColor: customPrimaryColor),
      iconTheme: IconThemeData(color: Colors.white),
      actionsIconTheme: IconThemeData(color: Colors.white),
    ),
    primaryColor: customPrimaryColor,
  ),
  ThemeData(
    useMaterial3: false,
    colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.green),
   // fontFamily: 'Roboto',
    appBarTheme: AppBarTheme(
      elevation: 0,
      color: Colors.green,
      titleTextStyle: TextStyle(color: Colors.white, fontSize: 14.0),
      systemOverlayStyle: SystemUiOverlayStyle(statusBarColor: Colors.green[900]),
      iconTheme: IconThemeData(color: Colors.white),
      actionsIconTheme: IconThemeData(color: Colors.white),
    ),
    primaryColor: Colors.green,
  ),
  ThemeData(
    useMaterial3: false,
    colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.blueGrey),
    //fontFamily: 'Roboto',
    appBarTheme: AppBarTheme(
      elevation: 0,
      color: Colors.blueGrey,
      titleTextStyle: TextStyle(color: Colors.white, fontSize: 14.0),
      systemOverlayStyle: SystemUiOverlayStyle(statusBarColor: Colors.blueGrey[900]),
      iconTheme: IconThemeData(color: Colors.white),
      actionsIconTheme: IconThemeData(color: Colors.white),
    ),
    primaryColor: Colors.blueGrey,
  ),
];

// Column Types Constants
///BOC: Column types list, adding another type "Calculated"
///PURPOSE: This is used as a dropdown in the code, and is referred by the indexes as well, so if new data in inserted in between the list, code will break
///By: Archit ON 18-12-2025
List<String> kInventoryColumnTypes = [
  "Text",
  "Text - Not Null",
  "Number",
  "Number - Not Null",
  "Dropdown",
  "Radio buttons",
  "E-mail",
  "E-mail (Required)",
  "Web",
  "Web (Required)",
  "Date (Auto-Filled)",
  "Date (Selectable)",
  "Current Date and Time",
  "Time (Selectable)",
  "Longitude",
  "Latitude",
  "Calculated"
];

// BOC: Named constants for column type indices - Fix for GitHub Issue #16
// PURPOSE: Replace magic numbers with named constants for maintainability
// BY: Claude Code on 29-12-2025
const int kDropdownColumnTypeIndex = 4;
const int kRadioButtonsColumnTypeIndex = 5;
const int kCalculatedColumnTypeIndex = 16;
// Helper to check if a column type is "Calculated"
bool isCalculatedColumnType(String columnType) => columnType == kInventoryColumnTypes[kCalculatedColumnTypeIndex];
// EOC: Named constants

// Dropdown values for the types of the calculation rule types, By Archit on 18-12-2025
List<String> kCalculationRuleType = [
  "Increase by",  "Decrease by",
];

// Feature Constants
String kNoAds = 'No Ads';
String kRestrictBlank = 'Restricts blank entries in the Fields';
String kNumericValidation = 'Numeric data Validation';
String kRadioButtons = 'Enhance experience with Radio Button options';
String kDropdown = 'Gain more control with Dropdown options';
String kUnlimitedSheets = 'Create Unlimited number of Sheets';
String kUnlimitedEntries = 'Add Unlimited entries into Sheets';
String kImport = 'Import CSV/Excel Sheets';
String kSheetsFromTemplates = 'Create Sheets from Templates';
// Feature constant for 'Calculated Field'
String kCalculatedFieldFeature = 'Gain Access to Calculated Field';

String kAbility = 'Ability to create Enterprise in which multiple users can Log In';
String kFunctionality = 'Functionality to let people work on the same Sheet create under an enterprise';
String kSharedData = 'Share data among users almost instantaneously';
String kCloud = 'Cloud based sync between the data of the users';
String kFeatures = 'All the features of PRO+ are available in the Enterprise Edition';

// API Base URL
const String kBaseUrl =
    'https://api.yourdomain.com'; // Replace with your actual API base URL

// API Endpoints
const String kChangePasswordEndpoint = '/api/v1/enterprise/change-password';

/// EOC
