import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:barcodetosheet/common/constants.dart';
import 'package:barcodetosheet/database/dynamic_inventory_tables.dart';
import 'package:barcodetosheet/database/dynamic_tables.dart';
import 'package:barcodetosheet/database/table_inventory_sheets.dart';
import 'package:barcodetosheet/database/table_inventory_sheets_columns.dart';
import 'package:barcodetosheet/database/table_sheets.dart';
import 'package:barcodetosheet/helper/local_shared_preferences.dart';
import 'package:barcodetosheet/model/enterprise/enterprise_column_values.dart';
import 'package:barcodetosheet/provider/inventory_sheets_list_provider.dart';
import 'package:barcodetosheet/provider/sheets_list_provider.dart';
import 'package:barcodetosheet/screen/common/barcode_scanner.dart';
import 'package:barcodetosheet/screen/common/store.dart';
import 'package:barcodetosheet/screen/enterprise/enterprise_setup.dart';
import 'package:barcodetosheet/screen/enterprise/login.dart';
import 'package:excel/excel.dart' as exl;
import 'package:file_picker/file_picker.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart' hide Email;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import 'package:url_launcher/url_launcher.dart';
import '../database/table_inventory_sheets_column_type.dart';
import '../database/table_sheet_columns.dart';
import '../model/enterprise/enterprise_columns.dart';
import '../model/enterprise/enterprise_sheets.dart';
import '../model/enterprise/user.dart';
import '../provider/in_app_billing_provider.dart';
import '../screen/common/settings.dart';
import '../screen/common/widgets.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

import '../screen/enterprise/add_users.dart';
import '../screen/enterprise/subscription_payment.dart';
import 'package:path/path.dart' as path;
import 'background_tasks.dart';

/// BOC: Common Methods
/// PURPOSE: This file contains common methods that can be used across the application.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845

InterstitialAd? _interstitialAd; // Interstitial Ad for showing Ads.

/// BOC: Load Ad
/// PURPOSE: This method is used to load the Interstitial Ad.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
Future<void> loadAd() async {
  if (!await LocalSharedPreference().getShowAds()) {
    print('Ads are disabled');
    _interstitialAd = null;
    return;
  }
  await InterstitialAd.load(
    adUnitId: kInterstitialAdUnitId,
    request: AdRequest(),
    adLoadCallback: InterstitialAdLoadCallback(
      onAdLoaded: (InterstitialAd ad) {
        ad.fullScreenContentCallback = FullScreenContentCallback(
          onAdShowedFullScreenContent: (ad) {},
          onAdImpression: (ad) {},
          onAdFailedToShowFullScreenContent: (ad, err) {
            ad.dispose();
          },
          onAdDismissedFullScreenContent: (ad) async {
            await loadAd(); // Load the next ad after dismissal.
            ad.dispose();
          },
          onAdClicked: (ad) {},
        );
        _interstitialAd = ad;
      },
      onAdFailedToLoad: (LoadAdError error) {
        print('InterstitialAd failed to load: $error');
      },
    ),
  );
}

/// BOC: Show Confirmation Dialog
/// PURPOSE: This method is used to show the confirmation dialog.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [context] is the context of the screen.
/// [message] is the message to be shown in the dialog.
/// [onConfirm] is the function to be called on confirmation.
Future<bool?> showConfirmationDialog(BuildContext context, String message, {Function()? onConfirm}) async {
  return await showDialog<bool>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.amber[700],
              size: 28,
            ),
            SizedBox(width: 12),
            Text(
              'Confirmation',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[800],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(false);
            },
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Colors.grey[700],
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: onConfirm ??
                () {
                  Navigator.of(context).pop(true);
                },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: Text(
              'Proceed',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
        actionsPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      );
    },
  );
}

/// BOC: Show Alert Dialog for Deleting/ Editing  Sheet Data
/// PURPOSE: This method is used to show an alert dialog for deleting/editing the sheet data.
/// BY: Anurag Chauhan ON 23-04-2024
/// TASK ID: 148845
/// [context] is the context of the screen.
/// [sheetName] is the name of the sheet.
/// [rowNo] is the row number of the data.
Future<String> showDataAlertDialog(BuildContext context, String sheetName, int rowNo) async {
  String result = 'cancel';
  await showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          sheetName,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).primaryColor,
            fontSize: 18,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Row #$rowNo',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'What would you like to do with this data?',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[800],
              ),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              result = 'edit';
              Navigator.of(context).pop();
            },
            icon: Icon(Icons.edit, color: Theme.of(context).primaryColor),
            label: Text(
              'Edit',
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () {
              result = 'delete';
              Navigator.of(context).pop();
            },
            icon: Icon(Icons.delete, color: Colors.red),
            label: Text(
              'Delete',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          OutlinedButton(
            onPressed: () {
              result = 'cancel';
              Navigator.of(context).pop();
            },
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.grey),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Colors.grey[700],
              ),
            ),
          ),
        ],
        actionsPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      );
    },
  );
  return result;
}

/// EOC

/// BOC: Get the current date and time in the format 'yyyy-MM-dd HH:mm:ss'
/// PURPOSE: This method is used to get the current date and time in the format 'yyyy-MM-dd HH:mm:ss'
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
String getCurrentDateTime() {
  DateTime now = DateTime.now();
  String currentDateTime = DateFormat('yyyy/MM/dd HH:mm:ss').format(now);
  return currentDateTime;
}

/// EOC

/// BOC: Export File
/// PURPOSE: This method is used to export the file.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [db] is the database object.
/// [context] is the context of the screen.
/// [sheetName] is the name of the sheet.
/// [sheetId] is the id of the sheet.
/// [showMessage] is the flag to show the message.
/// [module] is the module of the sheet.
/// [fileType] is the type of the file to be exported.
/// Returns the name of the file.
Future<void> exportFile(Database db, BuildContext context, String sheetName,
    String sheetId, bool showMessage, String module, String fileType) async {
  try {
    String filePath;
    if (fileType.toLowerCase() == 'xlsx') {
      filePath = await createDataToExportXLSX(sheetId, sheetName, db, module);
    } else if (fileType.toLowerCase() == 'csv') {
      filePath = await createDataToExportCSV(sheetId, sheetName, db, module);
    } else {
      throw Exception('Unsupported file type: $fileType');
    }

    // Ensure file exists
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('Export file not found', filePath);
    }

    // Get app's documents directory for temporary storage
    final appDir = await getApplicationDocumentsDirectory();
    final fileName = path.basename(filePath);
    final tempFilePath = path.join(appDir.path, fileName);

    // Copy file to app directory
    await file.copy(tempFilePath);

    try {
      // Share the file
      await Share.shareXFiles(
        [XFile(tempFilePath)],
        text: 'Exported $fileType file',
      );
    } finally {
      // Clean up temporary file
      final tempFile = File(tempFilePath);
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    }

    if (showMessage) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File exported successfully')),
      );
    }
  } catch (e, stackTrace) {
    print('Error exporting file: $e\n$stackTrace');
    Sentry.captureException(e, stackTrace: stackTrace);
    if (showMessage) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to export file. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

/// BOC: Create Data to Export XLSX
/// PURPOSE: This method is used to create the data to export to XLSX file.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [sheetId] is the id of the sheet.
/// [xlsxNameWithoutExtension] is the name of the XLSX file without extension.
/// [db] is the database object.
/// [module] is the module of the sheet.
/// Returns the path of the XLSX file.
Future<String> createDataToExportXLSX(String sheetId, String xlsxNameWithoutExtension, Database? db, String module) async {
  String xlsxNameWithExtension = '$xlsxNameWithoutExtension.xlsx';

  /**
   * BOC:
   */
  // Check if the ad is available and the module is not type 3
  if (_interstitialAd != null && module != kAppType3) {
    // Create a Completer to wait for ad dismissal
    Completer<void> adDismissedCompleter = Completer<void>();

    // Show the ad and complete the completer when the ad is dismissed
    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        adDismissedCompleter.complete(); // Complete when the ad is dismissed
        ad.dispose();
        loadAd(); // Load the next ad
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        adDismissedCompleter.complete(); // Complete even if there is an error
        ad.dispose();
      },
    );
    // Show the ad and wait until it's dismissed
    await _interstitialAd!.show();
    await adDismissedCompleter.future; // Wait until the ad is dismissed
  }

  List<dynamic> headerColumnsList;
  List<dynamic> columnsValuesList;

  try {
    if (module == kAppType2) {
      headerColumnsList = await TableInventorySheetsColumns.fetchAllSheetColumnsOfSheet(db!, sheetId);
      columnsValuesList = await DynamicInventoryTables.getAllRecords(db, sheetId);
    } else if (module == kAppType1) {
      headerColumnsList = await TableSheetColumns.fetchAllSheetColumnsOfSheet(db!, sheetId);
      columnsValuesList = await DynamicTables.getAllRecordsOfSheet(db, sheetId);
    } else {
      final firebaseEnterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
      headerColumnsList = await fetchFirebaseSheetColumns(firebaseEnterpriseId, sheetId);
      columnsValuesList = await fetchFirebaseSheetValues(firebaseEnterpriseId, sheetId, headerColumnsList);
      print('Columns: ${headerColumnsList.toString()}');
    }
    return await generateExcelFile(xlsxNameWithExtension, headerColumnsList, columnsValuesList, module);
  } catch (e, stackTrace) {
    print('Error: $e');
    print('Stack Trace: $stackTrace');
    Sentry.captureException(e, stackTrace: stackTrace);
    return '';
  }
}

/// BOC: Fetch Firebase Sheet Columns
/// PURPOSE: This method is used to fetch the columns of the sheet from Firebase.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
/// [enterpriseId] is the id of the enterprise.
/// [sheetId] is the id of the sheet.
Future<List<dynamic>> fetchFirebaseSheetColumns(String enterpriseId, String sheetId) async {
  var dbColumns = FirebaseDatabase.instance.ref().child('sheet_columns').child(enterpriseId).child(sheetId);
  var fetchedColumns = EnterpriseSheetColumns.fromSnapshot(await dbColumns.get());
  return fetchedColumns;
}

/// BOC: Fetch Firebase Sheet Values
/// PURPOSE: This method is used to fetch the values of the sheet from Firebase.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
/// [enterpriseId] is the id of the enterprise.
/// [sheetId] is the id of the sheet.
/// [headerColumnsList] is the list of header columns.
Future<List<dynamic>> fetchFirebaseSheetValues(String enterpriseId, String sheetId, List<dynamic> headerColumnsList) async {
  var dbSheetValues = FirebaseDatabase.instance.ref().child('sheet_values').child(enterpriseId).child(sheetId);
  final preData = (await dbSheetValues.get()).value;
  final data = preData == null ? {} : preData as Map<dynamic, dynamic>;
  final columnIds = headerColumnsList.map((e) => e.id).toList();

  final sortedValues = data.entries.toList()..sort((a, b) => a.key.compareTo(b.key));

  // Preparing columnsValuesList
  return sortedValues.map((entry) {
    var sheetData = Map<String, dynamic>.from(entry.value);
    return columnIds.map((id) {
      return sheetData.containsKey(id) ? sheetData[id].toString() : '';
    }).toList();
  }).toList();
}

/// BOC: Generate Excel File
/// PURPOSE: This method is used to generate the Excel file.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [xlsxNameWithExtension] is the name of the XLSX file with extension.
/// [headerColumnsList] is the list of header columns.
/// [columnsValuesList] is the list of columns values.
/// [module] is the module of the sheet.
/// Returns the path of the XLSX file.
Future<String> generateExcelFile(String xlsxNameWithExtension, List<dynamic> headerColumnsList, List<dynamic> columnsValuesList, String module) async {
  try {
    var excel = exl.Excel.createExcel();
    var sheet = excel['Sheet1'];

    List<String> alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('');
    bool includeSerialNumber = module != kAppType3;

    if (includeSerialNumber) {
      sheet.cell(exl.CellIndex.indexByString('A1')).value = exl.TextCellValue('S. No.');
    }

    for (int i = 0; i < headerColumnsList.length; i++) {
      var cellIndex = includeSerialNumber
          ? exl.CellIndex.indexByString('${alphabet[i + 1]}1')
          : exl.CellIndex.indexByString('${alphabet[i]}1');
      sheet.cell(cellIndex).value = exl.TextCellValue(headerColumnsList[i].columnName);
    }

    for (int i = 0; i < columnsValuesList.length; i++) {
      if (includeSerialNumber) {
        sheet.cell(exl.CellIndex.indexByString('A${i + 2}')).value = exl.IntCellValue(i + 1);
      }
      for (int j = includeSerialNumber ? 1 : 0; j < columnsValuesList[i].length; j++) {
        var cellIndex = exl.CellIndex.indexByString('${alphabet[j]}${i + 2}');
        sheet.cell(cellIndex).value = exl.TextCellValue(columnsValuesList[i][j]);
      }
    }

    if (!await getPermissions()) {
      return '';
    }

    Directory? directory = await getExternalStorageDirectory();
    String filePath = '${directory?.path}/$xlsxNameWithExtension';

    // Check if the file exists and increment the name if necessary
    //filePath = await getUniqueFilePath(filePath);

    var file = File(filePath);
    List<int>? bytes = excel.encode();

    if (bytes != null) {
      await file.writeAsBytes(bytes);
    } else {
      print('Bytes are null');
    }

    print('File Path :- $filePath}');

    return filePath;
  } catch (e, stackTrace) {
    print('Error generating Excel file: $e');
    print('Stack Trace: $stackTrace');
    Sentry.captureException(e, stackTrace: stackTrace);
    return '';
  }
}


/// BOC: to get the unique path for saving files
/// PURPOSE: This method is used to get the unique path for saving files.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
Future<String> getUniqueFilePath(String filePath) async {
  int counter = 1;
  String baseName = filePath.substring(0, filePath.lastIndexOf('.'));
  String extension = filePath.substring(filePath.lastIndexOf('.'));

  while (await File(filePath).exists()) {
    filePath = '$baseName($counter)$extension';
    counter++;
  }

  return filePath;
}


/// EOC : Create Data to Export XLSX

/// BOC: Create Data to Export CSV
/// PURPOSE: This method is used to create the data to export to CSV file.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [sheetId] is the id of the sheet.
/// [csvNameWithoutExtension] is the name of the CSV file without extension.
/// [db] is the database object.
/// [module] is the module of the sheet.
/// Returns the path of the CSV file.
Future<String> createDataToExportCSV(String sheetId, String csvNameWithoutExtension, Database? db, String module) async {
  String csvNameWithExtension = '$csvNameWithoutExtension.csv';
  // Check if the ad is available and the module is not type 3
  if (_interstitialAd != null && module != kAppType3) {
    // Create a Completer to wait for ad dismissal
    Completer<void> adDismissedCompleter = Completer<void>();

    // Show the ad and complete the completer when the ad is dismissed
    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        adDismissedCompleter.complete(); // Complete when the ad is dismissed
        ad.dispose();
        loadAd(); // Load the next ad
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        adDismissedCompleter.complete(); // Complete even if there is an error
        ad.dispose();
      },
    );

    // Show the ad and wait until it's dismissed
    await _interstitialAd!.show();
    await adDismissedCompleter.future; // Wait until the ad is dismissed
  }
  dynamic headerColumnsList;
  dynamic columnsValuesList;

  if (module == kAppType2) {
    headerColumnsList = await TableInventorySheetsColumns.fetchAllSheetColumnsOfSheet(db!, sheetId);
    columnsValuesList = await DynamicInventoryTables.getAllRecords(db, sheetId);
  } else if (module == kAppType1) {
    headerColumnsList = await TableSheetColumns.fetchAllSheetColumnsOfSheet(db!, sheetId);
    columnsValuesList = await DynamicTables.getAllRecordsOfSheet(db, sheetId);
  } else {
    try {
      final firebaseEnterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
      headerColumnsList = await fetchFirebaseSheetColumns(firebaseEnterpriseId, sheetId);
      columnsValuesList = await fetchFirebaseSheetValues(firebaseEnterpriseId, sheetId, headerColumnsList);
    } catch (e, stackTrace) {
      print('Error fetching columns or values: $e');
      print('Stack Trace: $stackTrace');
      Sentry.captureException(e, stackTrace: stackTrace);
      return '';
    }
  }

  try {
    bool status = await getPermissions();
    if (!status) {
      return '';
    }

    Directory? directory = await getExternalStorageDirectory();
    String filePath = '${directory?.path}/$csvNameWithExtension';

    File file = File(filePath);
    String csvData = '';

    bool includeSerialNumber = module != kAppType3;
    if (includeSerialNumber) {
      csvData = 'S. No.,';
    }

    for (int i = 0; i < headerColumnsList.length; i++) {
      csvData += '${headerColumnsList[i].columnName},';
    }
    csvData = csvData.substring(0, csvData.length - 1);
    csvData += '\n';

    for (int i = 0; i < columnsValuesList.length; i++) {
      for (int j = 0; j < columnsValuesList[i].length; j++) {
        csvData += '${columnsValuesList[i][j]},';
      }
      csvData = csvData.substring(0, csvData.length - 1);
      csvData += '\n';
    }

    await file.writeAsString(csvData);
    return filePath;
  } catch (e, stackTrace) {
    print(e.toString());
    print(stackTrace);
    Sentry.captureException(e, stackTrace: stackTrace);
    return '';
  }
}

/// BOC: Create Data to Export XML
/// PURPOSE: This method is used to create the data to export to XML file.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [sheetId] is the id of the sheet.
/// [xmlNameWithoutExtension] is the name of the XML file without extension.
/// [db] is the database object.
/// [module] is the module of the sheet.
/// Returns the path of the XML file.
Future<String> createDataToExportXML(String sheetId, String xmlNameWithoutExtension, Database? db, String module) async {
  String xmlNameWithExtension = '$xmlNameWithoutExtension.xml';
  // Check if the ad is available and the module is not type 3
  if (_interstitialAd != null && module != kAppType3) {
    // Create a Completer to wait for ad dismissal
    Completer<void> adDismissedCompleter = Completer<void>();

    // Show the ad and complete the completer when the ad is dismissed
    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        adDismissedCompleter.complete(); // Complete when the ad is dismissed
        ad.dispose();
        loadAd(); // Load the next ad
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        adDismissedCompleter.complete(); // Complete even if there is an error
        ad.dispose();
      },
    );

    // Show the ad and wait until it's dismissed
    await _interstitialAd!.show();
    await adDismissedCompleter.future; // Wait until the ad is dismissed
  }
  dynamic headerColumnsList;
  dynamic columnsValuesList;

  if (module == kAppType2) {
    headerColumnsList = await TableInventorySheetsColumns.fetchAllSheetColumnsOfSheet(db!, sheetId);
    columnsValuesList = await DynamicInventoryTables.getAllRecords(db, sheetId);
  } else if (module == kAppType1) {
    headerColumnsList = await TableSheetColumns.fetchAllSheetColumnsOfSheet(db!, sheetId);
    columnsValuesList = await DynamicTables.getAllRecordsOfSheet(db, sheetId);
  } else {
    try {
      final firebaseEnterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
      headerColumnsList = await fetchFirebaseSheetColumns(firebaseEnterpriseId, sheetId);
      columnsValuesList = await fetchFirebaseSheetValues(firebaseEnterpriseId, sheetId, headerColumnsList);
    } catch (e, stackTrace) {
      print('Error fetching columns or values: $e');
      print('Stack Trace: $stackTrace');
      Sentry.captureException(e, stackTrace: stackTrace);
      return '';
    }
  }

  try {
    bool status = await getPermissions();
    if (!status) {
      return '';
    }

    Directory? directory = await getExternalStorageDirectory();
    String filePath = '${directory?.path}/$xmlNameWithExtension';
    //filePath = await getUniqueFilePath(filePath);

    File file = File(filePath);
    String xmlData = '<?xml version="1.0" encoding="UTF-8"?>\n';
    xmlData += '<$xmlNameWithoutExtension>\n';

    bool includeSerialNumber = module != kAppType3;

    for (int i = 0; i < columnsValuesList.length; i++) {
      xmlData += '\t<Row>\n';
      if (includeSerialNumber) {
        xmlData += '\t\t<SNo>${i + 1}</SNo>\n';
      }
      for (int j = includeSerialNumber? 1 : 0; j < columnsValuesList[i].length; j++) {
        var columnName = includeSerialNumber ? headerColumnsList[j - 1].columnName : headerColumnsList[j].columnName;
        xmlData += '\t\t<$columnName>${columnsValuesList[i][j]}</$columnName>\n';
      }
      xmlData += '\t</Row>\n';
    }
    xmlData += '</$xmlNameWithoutExtension>';

    await file.writeAsString(xmlData);
    return filePath;
  } catch (e, stackTrace) {
    print(e.toString());
    print(stackTrace);
    Sentry.captureException(e, stackTrace: stackTrace);
    return '';
  }
}


/// BOC: Import Excel or CSV File
/// PURPOSE: This method is used to import the Excel or CSV file.
/// BY: Anurag Chauhan ON 13-05-2024
/// TASK ID: 148845
/// [db] is the database object.
/// [sheetName] is the name of the sheet.
/// [noOfColumns] is the number of columns in the sheet.
/// [module] is the module of the sheet.
/// [onProgress] is the callback function to track progress.
/// Returns the message.
Future<String> importExcelOrCSVFile(
  Database db,
  String sheetName,
  int noOfColumns,
  String module, {
  Function(Map<String, dynamic>)? onProgress,
}) async {
  String filePath;
  bool status = await getPermissions();
  if (!status) {
    return 'Please provide the Storage permission to import the file';
  }

  // Open File picker
  FilePickerResult? result = await FilePicker.platform.pickFiles(
    allowMultiple: false,
    allowedExtensions: ['xlsx', 'xls', 'csv'],
    type: FileType.custom,
  );

  if (result != null) {
    filePath = result.files.single.path!;
  } else {
    return 'No file selected';
  }

  try {
    if (filePath.endsWith('.xlsx') || filePath.endsWith('.xls')) {
      return await importExcelFile(
        db,
        sheetName,
        noOfColumns,
        filePath,
        module,
        onProgress: onProgress,
      );
    } else if (filePath.endsWith('.csv')) {
      return await importCSVFile(
        db,
        sheetName,
        noOfColumns,
        filePath,
        module,
        onProgress: onProgress,
      );
    } else {
      return 'Invalid file format';
    }
  } catch (e, stackTrace) {
    print('Error importing file: $e');
    Sentry.captureException(e, stackTrace: stackTrace);
    return 'Error importing file ${e.toString()}';
  }
}

/// BOC: Import Excel File
/// PURPOSE: This method is used to import the Excel file.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [db] is the database object.
/// [sheetName] is the name of the sheet.
/// [noOfColumns] is the number of columns in the sheet.
/// [filePath] is the path of the file.
/// Returns the message.
Future<String> importExcelFile(
  Database db,
  String sheetName,
  int noOfColumns,
  String filePath,
  String module, {
  Function(Map<String, dynamic>)? onProgress,
}) async {
  try {
    var bytes = File(filePath).readAsBytesSync();
    var excel = exl.Excel.decodeBytes(bytes);
    var sheet = excel.sheets['Sheet1'];
    List<String> columns = [];
    for (int i = 0; i < noOfColumns; i++) {
      if (sheet?.cell(exl.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0)).value != null) {
        columns.add(sheet!.cell(exl.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0)).value.toString());
      }
    }

    // Convert Excel data to list format for background processing
    List<List<String>> data = [];
    for (int i = 1; i < sheet!.maxRows; i++) {
      List<String> row = [];
      for (int j = 0; j < columns.length; j++) {
        row.add(sheet.cell(exl.CellIndex.indexByColumnRow(columnIndex: j, rowIndex: i)).value.toString());
      }
      data.add(row);
    }

    if (module == '') {
      // Create sheet and columns first
      await TableInventorySheets.insertNewSheet(db, sheetName, getCurrentDateTime(), null);
      int lastInsertedId = await TableInventorySheets.getLastInsertedId(db);
      print('Last Inserted ID: $lastInsertedId');
      
      List<InventorySheetColumn> columnNames = [];
      HashMap<int, List<InventorySheetColumnType>?> hashMap = HashMap();
      for (int i = 0; i < columns.length; i++) {
        columnNames.add(InventorySheetColumn(
          columnName: columns[i],
          id: '',
          columnType: 'Text',
          isScannable: false,
          isUnique: false,
        ));
        hashMap[i] = null;
      }
      
      final columnIds = await TableInventorySheetsColumns.insertColumns(
        db,
        lastInsertedId.toString(),
        columnNames,
        hashMap,
        getCurrentDateTime(),
      );
      await DynamicInventoryTables.createTable(db, lastInsertedId.toString(), columnIds);

      // Process data in background
      await ImportData.importDataInBackground(
        db: db,
        sheetId: lastInsertedId.toString(),
        data: data,
        onProgress: onProgress ?? (_) {},
        isInventory: true,
      );
    } else {
      // Enterprise mode
      String enterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
      String enterpriseName = await LocalSharedPreference().getEnterpriseName();
      String userName = await LocalSharedPreference().getUserName();
      String userId = encodeEmail(await LocalSharedPreference().getEmailId());
      String currentDateTime = getCurrentDateTime();

      // Create sheet in Firebase
      var dbSheets = FirebaseDatabase.instance.ref().child('sheets').child(enterpriseId);
      String sheetId = dbSheets.push().key!;
      EnterpriseSheets enterpriseSheets = EnterpriseSheets(
        id: sheetId,
        sheetName: sheetName,
        enterpriseName: enterpriseName,
        isLocked: false,
        lockedById: userId,
        lockedByUser: userName,
        modifiedDate: currentDateTime,
        ownerId: userId,
        ownerName: userName,
      );
      await dbSheets.child(sheetId).set(enterpriseSheets.toMap());

      // Create columns in Firebase
      var dbColumns = FirebaseDatabase.instance.ref().child('sheet_columns').child(enterpriseId).child(sheetId);
      List<EnterpriseSheetColumns> enterpriseSheetColumns = [];
      for (int i = 0; i < columns.length; i++) {
        String columnId = dbColumns.push().key!;
        enterpriseSheetColumns.add(EnterpriseSheetColumns(
          id: columnId,
          columnName: columns[i],
          columnType: 'Text',
          isScannable: false,
          isUnique: false,
          sheetId: sheetId,
          createdDate: currentDateTime,
          modifiedDate: currentDateTime,
          isUniqueValidated: false,
          columnValues: [],
        ));
      }

      Map<String, Map<String, dynamic>> columnsBatch = {};
      for (EnterpriseSheetColumns enterpriseSheetColumn in enterpriseSheetColumns) {
        columnsBatch[enterpriseSheetColumn.id] = enterpriseSheetColumn.toMap();
      }
      await dbColumns.set(columnsBatch);

      // Process data in background
      await ImportData.importDataInBackground(
        db: db,
        sheetId: sheetId,
        data: data,
        onProgress: onProgress ?? (_) {},
        isInventory: false,
        isEnterprise: true,
      );
    }

    return 'Data imported successfully';
  } catch (e, stackTrace) {
    print('Error importing Excel file: $e');
    print(stackTrace);
    Sentry.captureException(e, stackTrace: stackTrace);
    return 'Error importing Excel file ${e.toString()}';
  }
}

/// BOC: Import CSV File
/// PURPOSE: This method is used to import the CSV file.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [db] is the database object.
/// [sheetName] is the name of the sheet.
/// [noOfColumns] is the number of columns in the sheet.
/// [filePath] is the path of the file.
/// Returns the message.
Future<String> importCSVFile(
  Database db,
  String sheetName,
  int noOfColumns,
  String filePath,
  String module, {
  Function(Map<String, dynamic>)? onProgress,
}) async {
  try {
    List<String> lines = File(filePath).readAsLinesSync();
    List<String> columns = lines[0].split(',');

    // Convert CSV data to list format for background processing
    List<List<String>> data = [];
    for (int i = 1; i < lines.length; i++) {
      List<String> rowValues = lines[i].split(',');
      data.add(rowValues);
    }

    if (module == '') {
      // Create sheet and columns first
      await TableInventorySheets.insertNewSheet(db, sheetName, getCurrentDateTime(), null);
      int lastInsertedId = await TableInventorySheets.getLastInsertedId(db);
      print('Last Inserted ID: $lastInsertedId');
      
      List<InventorySheetColumn> columnNames = [];
      HashMap<int, List<InventorySheetColumnType>?> hashMap = HashMap();
      for (int i = 0; i < columns.length; i++) {
        columnNames.add(InventorySheetColumn(
          columnName: columns[i],
          id: '',
          columnType: 'Text',
          isScannable: false,
          isUnique: false,
        ));
        hashMap[i] = null;
      }
      
      final columnIds = await TableInventorySheetsColumns.insertColumns(
        db,
        lastInsertedId.toString(),
        columnNames,
        hashMap,
        getCurrentDateTime(),
      );
      await DynamicInventoryTables.createTable(db, lastInsertedId.toString(), columnIds);

      // Process data in background
      await ImportData.importDataInBackground(
        db: db,
        sheetId: lastInsertedId.toString(),
        data: data,
        onProgress: onProgress ?? (_) {},
        isInventory: true,
      );
    } else {
      // Enterprise mode
      String enterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
      String enterpriseName = await LocalSharedPreference().getEnterpriseName();
      String userName = await LocalSharedPreference().getUserName();
      String userId = encodeEmail(await LocalSharedPreference().getEmailId());
      String currentDateTime = getCurrentDateTime();

      // Create sheet in Firebase
      var dbSheets = FirebaseDatabase.instance.ref().child('sheets').child(enterpriseId);
      String sheetId = dbSheets.push().key!;
      EnterpriseSheets enterpriseSheets = EnterpriseSheets(
        id: sheetId,
        sheetName: sheetName,
        enterpriseName: enterpriseName,
        isLocked: false,
        lockedById: userId,
        lockedByUser: userName,
        modifiedDate: currentDateTime,
        ownerId: userId,
        ownerName: userName,
      );
      await dbSheets.child(sheetId).set(enterpriseSheets.toMap());

      // Create columns in Firebase
      var dbColumns = FirebaseDatabase.instance.ref().child('sheet_columns').child(enterpriseId).child(sheetId);
      List<EnterpriseSheetColumns> enterpriseSheetColumns = [];
      for (int i = 0; i < columns.length; i++) {
        String columnId = dbColumns.push().key!;
        enterpriseSheetColumns.add(EnterpriseSheetColumns(
          id: columnId,
          columnName: columns[i],
          columnType: 'Text',
          isScannable: false,
          isUnique: false,
          sheetId: sheetId,
          createdDate: currentDateTime,
          modifiedDate: currentDateTime,
          isUniqueValidated: false,
          columnValues: [],
        ));
      }

      Map<String, Map<String, dynamic>> columnsBatch = {};
      for (EnterpriseSheetColumns enterpriseSheetColumn in enterpriseSheetColumns) {
        columnsBatch[enterpriseSheetColumn.id] = enterpriseSheetColumn.toMap();
      }
      await dbColumns.set(columnsBatch);

      // Process data in background
      await ImportData.importDataInBackground(
        db: db,
        sheetId: sheetId,
        data: data,
        onProgress: onProgress ?? (_) {},
        isInventory: false,
        isEnterprise: true,
      );
    }

    return 'Data imported successfully';
  } catch (e, stackTrace) {
    print('Error importing CSV file: $e');
    Sentry.captureException(e, stackTrace: stackTrace);
    return 'Error importing CSV file ${e.toString()}';
  }
}

/// BOC: getPermissions method
/// PURPOSE: This method is used to get the permissions for the Storage to Save the EXCEL File.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
Future<bool> getPermissions() async {
  final statusStoragePermission = await Permission.accessMediaLocation.request();
  final statusNotificationPermission = await FlutterLocalNotificationsPlugin()
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();
  return statusStoragePermission.isGranted && statusNotificationPermission == true;
}

/// BOC: Show SnackBar
/// PURPOSE: This method is used to show the SnackBar.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [context] is the context of the screen.
/// [message] is the message to be shown in the SnackBar.
void showSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(message),
  ));
}

/// BOC: Send Email with Attachment
/// PURPOSE: This method is used to send the email with attachment.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [context] is the BuildContext for showing error messages
/// [subject] is the subject of the email.
/// [body] is the body of the email.
/// [filePath] is the path of the file to be attached.
Future<void> sendEmailWithAttachment(
  String subject,
  String body,
  String filePath, {
  BuildContext? context,
}) async {
  try {
    // Ensure the file exists
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('File not found', filePath);
    }

    // Get the app's local directory
    final appDir = await getApplicationDocumentsDirectory();
    final fileName = path.basename(filePath);

    // Copy file to app directory if it's not already there
    final destinationPath = path.join(appDir.path, fileName);
    if (filePath != destinationPath) {
      await file.copy(destinationPath);
    }

    final Email email = Email(
      subject: subject,
      body: body,
      attachmentPaths: [destinationPath],
    );

    try {
      await FlutterEmailSender.send(email);
    } catch (e) {
      // Clean up the copied file
      final copiedFile = File(destinationPath);
      if (await copiedFile.exists()) {
        await copiedFile.delete();
      }
      rethrow;
    }

    // Clean up the copied file after sending
    final copiedFile = File(destinationPath);
    if (await copiedFile.exists()) {
      await copiedFile.delete();
    }
  } catch (e, stackTrace) {
    print('Failed to send email: $e');
    Sentry.captureException(e, stackTrace: stackTrace);

    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send email. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }

    throw 'Failed to send email: $e';
  }
}

/// BOC: Show Sheet Options
/// PURPOSE: This method is used to show the options for the sheet.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [context] is the context of the screen.
/// [db] is the database object.
/// [sheetName] is the name of the sheet.
/// [sheetId] is the id of the sheet.
/// [_editSheet] is the function to edit the sheet.
/// [_deleteSheet] is the function to delete the sheet.
/// [_onClick] is the function to handle the click event.
/// [module] is the module of the sheet.
void showSheetOptions(BuildContext context, Database db, String sheetName, String sheetId, Function _editSheet, Function _deleteSheet,
    Function _onClick, String module) {
  showModalBottomSheet(
    context: context,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    backgroundColor: Colors.white,
    isScrollControlled: true,
    builder: (context1) {
      return SingleChildScrollView(
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  children: [
                    Icon(
                      Icons.settings,
                      color: Theme.of(context).primaryColor,
                      size: 24,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Sheet Options',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(),
              _buildOptionTile(
                icon: Icons.edit,
                title: 'Edit Sheet',
                subtitle: 'Modify sheet name and columns',
                iconColor: Colors.blue,
                onTap: () {
                  Navigator.pop(context, 'Edit');
                  _editSheet(context, sheetName, sheetId);
                },
              ),
              _buildOptionTile(
                icon: Icons.visibility,
                title: 'Preview Sheet',
                subtitle: 'View sheet in read-only mode',
                iconColor: Theme.of(context).primaryColor,
                onTap: () {
                  Navigator.pop(context, 'Preview');
                  _onClick(context, sheetId, sheetName, isPreview: true);
                },
              ),
              _buildOptionTile(
                icon: Icons.file_download,
                title: 'Export as Excel',
                subtitle: 'Save sheet as .xlsx file',
                iconColor: Colors.amber[700]!,
                onTap: () async {
                  try {
                    exportFile(db, context, sheetName, sheetId, true, module, 'xlsx');
                  } catch (e, stackTrace) {
                    print('Error exporting XLSX file: $e');
                    print('Stack Trace: $stackTrace');
                    Sentry.captureException(e, stackTrace: stackTrace);
                  }
                  Navigator.pop(context, 'Export EXCEL');
                },
              ),
              _buildOptionTile(
                icon: Icons.file_present,
                title: 'Export as CSV',
                subtitle: 'Save sheet as .csv file',
                iconColor: Colors.orange,
                onTap: () {
                  try {
                    exportFile(db, context, sheetName, sheetId, true, module, 'csv');
                  } catch (e, stackTrace) {
                    print('Error exporting CSV file: $e');
                    Sentry.captureException(e, stackTrace: stackTrace);
                  }
                  Navigator.pop(context, 'Export CSV');
                },
              ),
              _buildOptionTile(
                icon: Icons.email,
                title: 'Email Excel',
                subtitle: 'Send sheet as Excel attachment',
                iconColor: Colors.indigo,
                onTap: () async {
                  try {
                    final filePath = await createDataToExportXLSX(
                        sheetId.toString(), sheetName, db, module);
                    await sendEmailWithAttachment(
                      "Regarding EXCEL",
                      "Hi there, please find the attachment",
                      filePath,
                      context: context,
                    );
                  } catch (e, stackTrace) {
                    print('Error emailing Excel file: $e');
                    Sentry.captureException(e, stackTrace: stackTrace);
                  }
                  Navigator.pop(context, 'Email Excel');
                },
              ),
              _buildOptionTile(
                icon: Icons.email_outlined,
                title: 'Email CSV',
                subtitle: 'Send sheet as CSV attachment',
                iconColor: Colors.purple,
                onTap: () async {
                  try {
                    final filePath = await createDataToExportCSV(
                        sheetId.toString(), sheetName, db, module);
                    await sendEmailWithAttachment(
                      "Regarding CSV",
                      "Hi there, please find the attachment",
                      filePath,
                      context: context,
                    );
                  } catch (e, stackTrace) {
                    print('Error emailing CSV file: $e');
                    Sentry.captureException(e, stackTrace: stackTrace);
                  }
                  Navigator.pop(context, 'Email CSV');
                },
              ),
              _buildOptionTile(
                icon: Icons.content_copy,
                title: 'Copy Sheet without Data',
                subtitle: 'Create a duplicate with same structure',
                iconColor: Colors.teal,
                onTap: () async {
                  try {
                    final newSheetId = await copySheetWithColumns(db, sheetId, sheetName, module);
                    if (newSheetId != '') {
                      Provider.of<SheetsListProvider>(context, listen: false).fetchSheets();
                      Provider.of<InventorySheetsListProvider>(context, listen: false).fetchSheets();
                      showSnackBar(context, 'Sheet copied successfully');
                    } else {
                      showSnackBar(context, 'Error copying sheet');
                    }
                  } catch (e, stackTrace) {
                    print('Error copying sheet: $e');
                    Sentry.captureException(e, stackTrace: stackTrace);
                  }
                  Navigator.pop(context, 'Copy Sheet without Data');
                },
              ),
              _buildOptionTile(
                icon: Icons.copy_all,
                title: 'Copy Sheet with Data',
                subtitle: 'Create a complete duplicate',
                iconColor: Colors.cyan,
                onTap: () async {
                  try {
                    final newSheetId = await copySheetWithEntriesAndColumns(db, sheetId, sheetName, module);
                    if (newSheetId != '') {
                      Provider.of<SheetsListProvider>(context, listen: false).fetchSheets();
                      Provider.of<InventorySheetsListProvider>(context, listen: false).fetchSheets();
                      showSnackBar(context, 'Sheet copied successfully');
                    } else {
                      showSnackBar(context, 'Error copying sheet');
                    }
                  } catch (e, stackTrace) {
                    print('Error copying sheet: $e');
                    Sentry.captureException(e, stackTrace: stackTrace);
                  }
                  Navigator.pop(context, 'Copy Sheet with Data');
                },
              ),
              _buildOptionTile(
                icon: Icons.share,
                title: 'Upload to Drive or Share',
                subtitle: 'Share your sheet with others',
                iconColor: Colors.blue[800]!,
                onTap: () async {
                  try {
                    final filePath = await createDataToExportXLSX(sheetId.toString(), sheetName, db, module);
                    await uploadFileToDrive(filePath, sheetName);
                  } catch (e, stackTrace) {
                    print('Error uploading to Drive: $e');
                    Sentry.captureException(e, stackTrace: stackTrace);
                  }
                  Navigator.pop(context, 'Upload to Drive');
                },
              ),
              _buildOptionTile(
                icon: Icons.delete,
                title: 'Delete Sheet',
                subtitle: 'Permanently remove this sheet',
                iconColor: Colors.red,
                onTap: () {
                  Navigator.pop(context, 'Delete');
                  _deleteSheet(context, sheetId, sheetName);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _buildOptionTile({
  required IconData icon,
  required String title,
  required String subtitle,
  required Color iconColor,
  required VoidCallback onTap,
}) {
  return ListTile(
    leading: Container(
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        icon,
        color: iconColor,
      ),
    ),
    title: Text(
      title,
      style: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 16,
      ),
    ),
    subtitle: Text(
      subtitle,
      style: TextStyle(
        fontSize: 12,
        color: Colors.grey[600],
      ),
    ),
    onTap: onTap,
  );
}

/// BOC: Copy Sheet with Entries
/// PURPOSE: This method is used to copy the sheet with entries.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
copySheetWithEntries(Database db, String sheetId, String sheetName, String module) async {
  sheetName = sheetName + '_Copy';
  try {
    var headerColumnsList;
    var columnsValuesList;
    if (module == kAppType2) {
      if(await LocalSharedPreference().getShowAds()){
        var sheets = await TableInventorySheets.fetchAllSheets(db, 'all');
        if(sheets.length == 2){
          return;
        }
      }
      headerColumnsList = await TableInventorySheetsColumns.fetchAllSheetColumnsOfSheet(db, sheetId);
      columnsValuesList = await DynamicInventoryTables.getAllRecords(db, sheetId);
    } else if (module == kAppType1) {
      headerColumnsList = await TableSheetColumns.fetchAllSheetColumnsOfSheet(db, sheetId);
      columnsValuesList = await DynamicTables.getAllRecordsOfSheet(db, sheetId);
    } else {
      var firebaseEnterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
      headerColumnsList = await fetchFirebaseSheetColumns(firebaseEnterpriseId, sheetId);
      columnsValuesList = await fetchFirebaseSheetValues(firebaseEnterpriseId, sheetId, headerColumnsList);
    }

    if (module == kAppType2) {
      try {
        await TableInventorySheets.insertNewSheet(db, sheetName, getCurrentDateTime(), null);
        var lastInsertedId = await TableInventorySheets.getLastInsertedId(db);
        print('Created new inventory sheet with ID: $lastInsertedId');
        
        List<InventorySheetColumn> columnNames = [];
        HashMap<int, List<InventorySheetColumnType>?> hashMap = HashMap();
        
        for (int i = 0; i < headerColumnsList.length; i++) {
          columnNames.add(InventorySheetColumn(
            columnName: headerColumnsList[i].columnName,
            id: '',
            columnType: headerColumnsList[i].columnType,
            isScannable: headerColumnsList[i].isScannable,
            isUnique: headerColumnsList[i].isUnique
          ));
          
          if (headerColumnsList[i].columnType == kInventoryColumnTypes[4] || 
              headerColumnsList[i].columnType == kInventoryColumnTypes[5]) {
            try {
              List<InventorySheetColumnType>? colValues = 
                  await TableInventorySheetsColumnType.fetchAllValuesOfColumnByID(db, headerColumnsList[i].id);
              List<InventorySheetColumnType>? colValues1 = [];
              
              for (int j = 0; j < colValues.length; j++) {
                print("Col Values = ${colValues[j].columnValue}");
                InventorySheetColumnType columnType = InventorySheetColumnType(
                  id: '',
                  columnId: '',
                  columnValue: colValues[j].columnValue,
                  isDefault: true,
                  createdDate: getCurrentDateTime(),
                  modifiedDate: getCurrentDateTime(),
                  updateFlag: '0',
                );
                colValues1.add(columnType);
              }
              hashMap[i] = colValues1;
            } catch (e) {
              print('Error fetching column values for column ${headerColumnsList[i].id}: $e');
              hashMap[i] = null;
            }
          } else {
            hashMap[i] = null;
          }
        }
        
        print("Columns prepared, creating table structure");
        var columnIds = await TableInventorySheetsColumns.insertColumns(
            db, lastInsertedId.toString(), columnNames, hashMap, getCurrentDateTime());
        await DynamicInventoryTables.createTable(db, lastInsertedId.toString(), columnIds);
        
        print("Table created, inserting ${columnsValuesList.length} data rows");
        int successCount = 0;
        
        for (int i = 0; i < columnsValuesList.length; i++) {
          try {
            if (columnsValuesList[i].length <= 1) {
              print('Skipping row $i - insufficient data');
              continue;
            }
            
            List<FieldIds> values = [];
            for (int j = 1; j < columnsValuesList[i].length; j++) {
              if (j - 1 < columnIds.length) {
                values.add(FieldIds(lastInsertedId.toString(), columnIds[j - 1], columnsValuesList[i][j]));
              }
            }
            
            if (values.isNotEmpty) {
              await DynamicInventoryTables.insertAllFormDataToDatabase(db, lastInsertedId.toString(), values);
              successCount++;
            }
          } catch (e) {
            print('Error inserting row $i: $e');
            // Continue with next row
          }
        }
        
        print("Successfully inserted $successCount rows out of ${columnsValuesList.length}");
      } catch (e) {
        print('Error creating inventory sheet: $e');
        throw e; // Rethrow to allow caller to handle the error
      }
    } else if (module == kAppType1) {
      try {
        await TableSheets.insertNewSheet(db, sheetName, getCurrentDateTime());
        var lastInsertedId = await TableSheets.getLastInsertedId(db);
        print('Created new standard sheet with ID: $lastInsertedId');
        
        List<String> columnNames = [];
        headerColumnsList.forEach((element) {
          columnNames.add(element.columnName);
        });
        
        var columnIds = await TableSheetColumns.insertColumns(
            db, lastInsertedId.toString(), columnNames, getCurrentDateTime());
        await DynamicTables.createTable(db, lastInsertedId.toString(), columnIds, getCurrentDateTime());
        
        print("Table created, inserting ${columnsValuesList.length} data rows");
        int successCount = 0;
        
        for (int i = 0; i < columnsValuesList.length; i++) {
          try {
            if (columnsValuesList[i].length <= 1) {
              print('Skipping row $i - insufficient data');
              continue;
            }
            
            List<FieldIds> values = [];
            for (int j = 1; j < columnsValuesList[i].length; j++) {
              if (j - 1 < columnIds.length) {
                values.add(FieldIds(lastInsertedId.toString(), columnIds[j-1], columnsValuesList[i][j]));
              }
            }
            
            if (values.isNotEmpty) {
              await DynamicTables.insertAllFormDataToDatabase(db, values, getCurrentDateTime());
              successCount++;
            }
          } catch (e) {
            print('Error inserting row $i: $e');
            // Continue with next row
          }
        }
        
        print("Successfully inserted $successCount rows out of ${columnsValuesList.length}");
      } catch (e) {
        print('Error creating standard sheet: $e');
        throw e; // Rethrow to allow caller to handle the error
      }
    }
    else {
      var firebaseEnterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
      var enterpriseName = await LocalSharedPreference().getEnterpriseName();
      var userName = await LocalSharedPreference().getUserName();
      var userId = encodeEmail(await LocalSharedPreference().getEmailId());
      var currentDateTime = getCurrentDateTime();
      var sheetsDb = FirebaseDatabase.instance.ref().child('sheets').child(firebaseEnterpriseId);
      var sheetId = sheetsDb
          .push()
          .key;
      var enterpriseSheets = EnterpriseSheets(
        id: sheetId,
        sheetName: sheetName,
        enterpriseName: enterpriseName,
        isLocked: false,
        lockedById: userId,
        lockedByUser: userName,
        modifiedDate: currentDateTime,
        ownerId: userId,
        ownerName: userName,
      );
      await sheetsDb.child(sheetId!).set(enterpriseSheets.toMap());
      var dbColumns = FirebaseDatabase.instance.ref().child('sheet_columns').child(firebaseEnterpriseId).child(sheetId);
      var enterpriseSheetColumns = [];
      for (int i = 0; i < headerColumnsList.length; i++) {
        var enterpriseSheetColumn = EnterpriseSheetColumns(
          id: dbColumns
              .push()
              .key!,
          columnName: headerColumnsList[i].columnName,
          columnType: 'Text',
          isScannable: false,
          isUnique: false,
          sheetId: sheetId,
          createdDate: currentDateTime,
          modifiedDate: currentDateTime,
          isUniqueValidated: false,
          columnValues: [],
        );
        enterpriseSheetColumns.add(enterpriseSheetColumn);
      }
      var columnsBatch = {};
      for (EnterpriseSheetColumns enterpriseSheetColumn in enterpriseSheetColumns) {
        columnsBatch[enterpriseSheetColumn.id] = enterpriseSheetColumn.toMap();
      }
      await dbColumns.set(columnsBatch);
      var dbSheetValues = FirebaseDatabase.instance.ref().child('sheet_values').child(firebaseEnterpriseId).child(sheetId);
      var valuesBatch = {};
      for (int i = 0; i < columnsValuesList.length; i++) {
        var values = {};
        for (int j = 0; j < columnsValuesList[i].length; j++) {
          values[enterpriseSheetColumns[j].id] = columnsValuesList[i][j];
        }
        values['is_locked'] = 'false';
        values['locked_by_user'] = '';
        values['updated_by_id'] = await LocalSharedPreference().getEmailId();
        values['modified_date'] = currentDateTime;
        values['updated_by_user'] = userName;
        var key = dbSheetValues
            .push()
            .key!;
        valuesBatch[key] = values;
      }
      await dbSheetValues.set(valuesBatch);
    }
  } catch(e, stackTrace){
    print(e);
    print(stackTrace);
    Sentry.captureException(e, stackTrace: stackTrace);
  }
}

/// BOC: Copy Sheet with Entries and Columns along with Column Types
/// PURPOSE: This method is used to copy the sheet with entries and columns along with column types.
/// BY: Anurag Chauhan ON 02-09-2024
/// TASK ID: 148845
copySheetWithEntriesAndColumns(Database db, String sheetId, String sheetName, String module) async {
  sheetName = sheetName + '_Copy';
  try {
    var headerColumnsList;
    var columnsValuesList;
    if (module == kAppType2) {
      if(await LocalSharedPreference().getShowAds()){
        var sheets = await TableInventorySheets.fetchAllSheets(db, 'all');
        if(sheets.length == 2){
          return;
        }
      }
      headerColumnsList = await TableInventorySheetsColumns.fetchAllSheetColumnsOfSheet(db, sheetId);
      columnsValuesList = await DynamicInventoryTables.getAllRecords(db, sheetId);
    } else if (module == kAppType1) {
      headerColumnsList = await TableSheetColumns.fetchAllSheetColumnsOfSheet(db, sheetId);
      columnsValuesList = await DynamicTables.getAllRecordsOfSheet(db, sheetId);
    } else {
      var firebaseEnterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
      headerColumnsList = await fetchFirebaseSheetColumns(firebaseEnterpriseId, sheetId);
      columnsValuesList = await fetchFirebaseSheetValues(firebaseEnterpriseId, sheetId, headerColumnsList);
    }

    if (module == kAppType2) {
      await TableInventorySheets.insertNewSheet(db, sheetName, getCurrentDateTime(), null);
      var lastInsertedId = await TableInventorySheets.getLastInsertedId(db);
      List<InventorySheetColumn> columnNames = [];
      HashMap<int, List<InventorySheetColumnType>?> hashMap = HashMap();
      for (int i = 0; i < headerColumnsList.length; i++) {
        columnNames.add(InventorySheetColumn(columnName: headerColumnsList[i].columnName,
            id: '',
            columnType: headerColumnsList[i].columnType,
            isScannable: headerColumnsList[i].isScannable,
            isUnique: headerColumnsList[i].isUnique));
        if (headerColumnsList[i].columnType == kInventoryColumnTypes[4] || headerColumnsList[i].columnType == kInventoryColumnTypes[5]) {
          List<InventorySheetColumnType>? colValues = await TableInventorySheetsColumnType.fetchAllValuesOfColumnByID(db, headerColumnsList[i].id);
          List<InventorySheetColumnType>? colValues1 = [];
          for (int j = 0; j < colValues.length; j++) {
            print("Col Values = ${colValues[j].columnValue}");
            InventorySheetColumnType columnType = InventorySheetColumnType(
              id: '',
              columnId: '',
              columnValue: colValues[j].columnValue,
              isDefault: true,
              createdDate: getCurrentDateTime(),
              modifiedDate: getCurrentDateTime(),
              updateFlag: '0',
            );
            colValues1.add(columnType);
          }
          hashMap[i] = colValues1;
        } else {
          hashMap[i] = null;
        }
      }
      print("hash map = $hashMap");
      var columnIds = await TableInventorySheetsColumns.insertColumns(
          db, lastInsertedId.toString(), columnNames, hashMap, getCurrentDateTime());
      await DynamicInventoryTables.createTable(db, lastInsertedId.toString(), columnIds);
      for (int i = 0; i < columnsValuesList.length; i++) {
        List<FieldIds> values = [];
        for (int j = 1; j < columnsValuesList[i].length; j++) {
          values.add(FieldIds(lastInsertedId.toString(), columnIds[j - 1], columnsValuesList[i][j]));
        }
        await DynamicInventoryTables.insertAllFormDataToDatabase(db, lastInsertedId.toString(), values);
      }
    } else if (module == kAppType1) {
      await TableSheets.insertNewSheet(db, sheetName, getCurrentDateTime());
      var lastInsertedId = await TableSheets.getLastInsertedId(db);
      List<String> columnNames = [];
      headerColumnsList.forEach((element) {
        columnNames.add(element.columnName);
      });
      var columnIds = await TableSheetColumns.insertColumns(db, lastInsertedId.toString(), columnNames, getCurrentDateTime());
      await DynamicTables.createTable(db, lastInsertedId.toString(), columnIds, getCurrentDateTime());
      for (int i = 0; i < columnsValuesList.length; i++) {
        List<FieldIds> values = [];
        for (int j = 1; j < columnsValuesList[i].length; j++) {
          values.add(FieldIds(lastInsertedId.toString(), columnIds[j-1], columnsValuesList[i][j]));
        }
        await DynamicTables.insertAllFormDataToDatabase(db, values, getCurrentDateTime());
      }
    }
    else {
      var firebaseEnterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
      var enterpriseName = await LocalSharedPreference().getEnterpriseName();
      var userName = await LocalSharedPreference().getUserName();
      var userId = encodeEmail(await LocalSharedPreference().getEmailId());
      var currentDateTime = getCurrentDateTime();
      var sheetsDb = FirebaseDatabase.instance.ref().child('sheets').child(firebaseEnterpriseId);
      var sheetId = sheetsDb
          .push()
          .key;
      var enterpriseSheets = EnterpriseSheets(
        id: sheetId,
        sheetName: sheetName,
        enterpriseName: enterpriseName,
        isLocked: false,
        lockedById: userId,
        lockedByUser: userName,
        modifiedDate: currentDateTime,
        ownerId: userId,
        ownerName: userName,
      );
      await sheetsDb.child(sheetId!).set(enterpriseSheets.toMap());
      var dbColumns = FirebaseDatabase.instance.ref().child('sheet_columns').child(firebaseEnterpriseId).child(sheetId);
      var enterpriseSheetColumns = [];
      for (int i = 0; i < headerColumnsList.length; i++) {
        List<ColumnValues> columnValues = [];
        if(headerColumnsList[i].columnValues != null){
          for(int j = 0; j < headerColumnsList[i].columnValues!.length; j++){
            ColumnValues columnValue = ColumnValues(
              columnId: '',
              columnName: headerColumnsList[i].columnValues![j].columnName,
              isDefault: false,
              createdDate: getCurrentDateTime(),
              modifiedDate: getCurrentDateTime(),
            );
            columnValues.add(columnValue);
          }
        }
        var enterpriseSheetColumn = EnterpriseSheetColumns(
          id: dbColumns
              .push()
              .key!,
          columnName: headerColumnsList[i].columnName,
          columnType: headerColumnsList[i].columnType,
          isScannable: headerColumnsList[i].isScannable,
          isUnique: headerColumnsList[i].isUnique,
          sheetId: sheetId,
          createdDate: currentDateTime,
          modifiedDate: currentDateTime,
          isUniqueValidated: false,
          columnValues: columnValues,
        );
        enterpriseSheetColumns.add(enterpriseSheetColumn);
      }
      var columnsBatch = {};
      for (EnterpriseSheetColumns enterpriseSheetColumn in enterpriseSheetColumns) {
        columnsBatch[enterpriseSheetColumn.id] = enterpriseSheetColumn.toMap();
      }
      await dbColumns.set(columnsBatch);
      var dbSheetValues = FirebaseDatabase.instance.ref().child('sheet_values').child(firebaseEnterpriseId).child(sheetId);
      var valuesBatch = {};
      for (int i = 0; i < columnsValuesList.length; i++) {
        var values = {};
        for (int j = 0; j < columnsValuesList[i].length; j++) {
          values[enterpriseSheetColumns[j].id] = columnsValuesList[i][j];
        }
        values['is_locked'] = 'false';
        values['locked_by_user'] = '';
        values['updated_by_id'] = await LocalSharedPreference().getEmailId();
        values['modified_date'] = currentDateTime;
        values['updated_by_user'] = userName;
        var key = dbSheetValues
            .push()
            .key!;
        valuesBatch[key] = values;
      }
      await dbSheetValues.set(valuesBatch);
    }
  } catch (e, stackTrace) {
    print(e);
    print(stackTrace);
    Sentry.captureException(e, stackTrace: stackTrace);
  }
}
/// EOC: Copy Sheet with Entries and Columns along with Column Types
/// PURPOSE: This method is used to copy the sheet with entries and columns along with column types.
/// BY: Anurag Chauhan ON 02-09-2024
/// TASK ID: 148845

/// BOC: Copy Sheet withColumns along with Column Types without Entries
/// PURPOSE: This method is used to copy the sheet with columns along with column types without entries.
/// BY: Anurag Chauhan ON 02-09-2024
/// TASK ID: 148845
copySheetWithColumns(Database db, String sheetId, String sheetName, String module) async {
  sheetName = sheetName + '_Copy';
  try {
    var headerColumnsList;
    if (module == kAppType2) {
      if(await LocalSharedPreference().getShowAds()){
        var sheets = await TableInventorySheets.fetchAllSheets(db, 'all');
        if(sheets.length == 2){
          return;
        }
      }
      headerColumnsList = await TableInventorySheetsColumns.fetchAllSheetColumnsOfSheet(db, sheetId);
    } else if (module == kAppType1) {
      headerColumnsList = await TableSheetColumns.fetchAllSheetColumnsOfSheet(db, sheetId);
    } else {
      var firebaseEnterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
      headerColumnsList = await fetchFirebaseSheetColumns(firebaseEnterpriseId, sheetId);
    }
    if (module == kAppType2) {
      await TableInventorySheets.insertNewSheet(db, sheetName, getCurrentDateTime(), null);
      var lastInsertedId = await TableInventorySheets.getLastInsertedId(db);
      List<InventorySheetColumn> columnNames = [];
      HashMap<int, List<InventorySheetColumnType>?> hashMap = HashMap();
      for (int i = 0; i < headerColumnsList.length; i++) {
        columnNames.add(InventorySheetColumn(columnName: headerColumnsList[i].columnName,
            id: '',
            columnType: headerColumnsList[i].columnType,
            isScannable: headerColumnsList[i].isScannable,
            isUnique: headerColumnsList[i].isUnique));
        if (headerColumnsList[i].columnType == kInventoryColumnTypes[4] || headerColumnsList[i].columnType == kInventoryColumnTypes[5]) {
          List<InventorySheetColumnType>? colValues = await TableInventorySheetsColumnType.fetchAllValuesOfColumnByID(db, headerColumnsList[i].id);
          List<InventorySheetColumnType>? colValues1 = [];
          for (int j = 0; j < colValues.length; j++) {
            print("Col Values = ${colValues[j].columnValue}");
            InventorySheetColumnType columnType = InventorySheetColumnType(
              id: '',
              columnId: '',
              columnValue: colValues[j].columnValue,
              isDefault: true,
              createdDate: getCurrentDateTime(),
              modifiedDate: getCurrentDateTime(),
              updateFlag: '0',
            );
            colValues1.add(columnType);
          }
          hashMap[i] = colValues1;
        } else {
          hashMap[i] = null;
        }
      }
      print("hashMap = $hashMap");
      var columnIds = await TableInventorySheetsColumns.insertColumns(
          db, lastInsertedId.toString(), columnNames, hashMap, getCurrentDateTime());
      await DynamicInventoryTables.createTable(db, lastInsertedId.toString(), columnIds);
    } else if (module == kAppType1) {
      await TableSheets.insertNewSheet(db, sheetName, getCurrentDateTime());
      var lastInsertedId = await TableSheets.getLastInsertedId(db);
      List<String> columnNames = [];
      headerColumnsList.forEach((element) {
        columnNames.add(element.columnName);
      });
      var columnIds = await TableSheetColumns.insertColumns(db, lastInsertedId.toString(), columnNames, getCurrentDateTime());
      await DynamicTables.createTable(db, lastInsertedId.toString(), columnIds, getCurrentDateTime());
    }
    else {
      var firebaseEnterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
      var enterpriseName = await LocalSharedPreference().getEnterpriseName();
      var userName = await LocalSharedPreference().getUserName();
      var userId = encodeEmail(await LocalSharedPreference().getEmailId());
      var currentDateTime = getCurrentDateTime();
      var sheetsDb = FirebaseDatabase.instance.ref().child('sheets').child(firebaseEnterpriseId);
      var sheetId = sheetsDb
          .push()
          .key;
      var enterpriseSheets = EnterpriseSheets(
        id: sheetId,
        sheetName: sheetName,
        enterpriseName: enterpriseName,
        isLocked: false,
        lockedById: userId,
        lockedByUser: userName,
        modifiedDate: currentDateTime,
        ownerId: userId,
        ownerName: userName,
      );
      await sheetsDb.child(sheetId!).set(enterpriseSheets.toMap());
      var dbColumns = FirebaseDatabase.instance.ref().child('sheet_columns').child(firebaseEnterpriseId).child(sheetId);
      var enterpriseSheetColumns = [];
      for (int i = 0; i < headerColumnsList.length; i++) {
        List<ColumnValues> columnValues = [];
        if(headerColumnsList[i].columnValues != null){
          for(int j = 0; j < headerColumnsList[i].columnValues!.length; j++){
            ColumnValues columnValue = ColumnValues(
              columnId: '',
              columnName: headerColumnsList[i].columnValues![j].columnName,
              isDefault: false,
              createdDate: getCurrentDateTime(),
              modifiedDate: getCurrentDateTime(),
            );
            columnValues.add(columnValue);
          }
        }
        var enterpriseSheetColumn = EnterpriseSheetColumns(
          id: dbColumns
              .push()
              .key!,
          columnName: headerColumnsList[i].columnName,
          columnType: headerColumnsList[i].columnType,
          isScannable: headerColumnsList[i].isScannable,
          isUnique: headerColumnsList[i].isUnique,
          sheetId: sheetId,
          createdDate: currentDateTime,
          modifiedDate: currentDateTime,
          isUniqueValidated: false,
          columnValues: columnValues,
        );
        enterpriseSheetColumns.add(enterpriseSheetColumn);
      }
      var columnsBatch = {};
      for (EnterpriseSheetColumns enterpriseSheetColumn in enterpriseSheetColumns) {
        columnsBatch[enterpriseSheetColumn.id] = enterpriseSheetColumn.toMap();
      }
      await dbColumns.set(columnsBatch);
    }
  } catch (e, stackTrace) {
    print(e);
    print(stackTrace);
    Sentry.captureException(e, stackTrace: stackTrace);
  }
}
/// EOC: Copy Sheet withColumns along with Column Types without Entries
/// PURPOSE: This method is used to copy the sheet with columns along with column types with entries.
/// BY: Anurag Chauhan ON 02-09-2024
/// TASK ID: 148845

uploadFileToDrive(String filePath, String sheetName) {
  final XFile file = XFile(filePath);
  Share.shareXFiles([file], text: 'Sharing $sheetName');
}

/// BOC: scanBarcode
/// PURPOSE: This method is used to scan the barcode.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// UPDATED: Migrated to mobile_scanner package
Future<String> scanBarcode(BuildContext context) async {
  final String? barcode = await Navigator.push<String>(
    context,
    MaterialPageRoute(
      builder: (context) => const BarcodeScannerScreen(),
    ),
  );
  if (barcode == null || barcode.isEmpty) {
    return '';
  }
  return barcode;
}
/// BOC: showUpgradeToProPlusDialog
/// PURPOSE: This method is used to show the dialog for upgrading to Pro+.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [context] is the context of the screen.
Future<void> showUpgradeToProPlusDialog(BuildContext context) async {
  await showDialog(
    context: context,
    builder: (BuildContext context) {
      return Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
        ),
        elevation: 8.0,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.0),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16.0),
                      topRight: Radius.circular(16.0),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.workspace_premium,
                        size: 28,
                        color: Colors.white,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Upgrade to Pro+',
                          style: TextStyle(
                            fontWeight: FontWeight.bold, 
                            color: Colors.white,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        "Pro+ Features",
                        style: TextStyle(
                          fontSize: 16.0, 
                          fontWeight: FontWeight.bold, 
                          color: Theme.of(context).primaryColor,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 16),
                      buildFeatureRow(kCheckIcon, kNoAds),
                      buildFeatureRow(kCheckIcon, kRestrictBlank),
                      buildFeatureRow(kCheckIcon, kNumericValidation),
                      buildFeatureRow(kCheckIcon, kRadioButtons),
                      buildFeatureRow(kCheckIcon, kDropdown),
                      buildFeatureRow(kCheckIcon, kUnlimitedSheets),
                      buildFeatureRow(kCheckIcon, kUnlimitedEntries),
                      SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8.0),
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.grey[200],
                                  foregroundColor: Colors.black87,
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 2,
                                ),
                                onPressed: () {
                                  Navigator.of(context, rootNavigator: true).pop();
                                },
                                child: Text(
                                  'Continue',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8.0),
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Theme.of(context).primaryColor,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 2,
                                ),
                                onPressed: () {
                                  print('Unlock PRO+');
                                  Navigator.pushNamed(context, Store.route).then((value) => Navigator.of(context, rootNavigator: true).pop());
                                },
                                child: Text(
                                  'Unlock PRO+',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// BOC: showAddAnEnterpriseDialog
/// PURPOSE: This method is used to show the dialog for adding an enterprise.
/// BY: Anurag Chauhan ON 22-05-2024
/// TASK ID: 148845
Future<void> showAddAnEnterpriseDialog(BuildContext context) async {
  await showDialog(
    context: context,
    builder: (BuildContext context) {
      return Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
        ),
        elevation: 8.0,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.0),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16.0),
                      topRight: Radius.circular(16.0),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.business_center_rounded,
                        size: 28,
                        color: Colors.white,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Add an Enterprise',
                          style: TextStyle(
                            fontWeight: FontWeight.bold, 
                            color: Colors.white,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        "Features of 'Barcode to sheet' Enterprise Edition",
                        style: TextStyle(
                          fontSize: 16.0, 
                          fontWeight: FontWeight.bold, 
                          color: Theme.of(context).primaryColor,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 16),
                      buildFeatureRow(kCheckIcon, kNoAds),
                      buildFeatureRow(kCheckIcon, kAbility),
                      buildFeatureRow(kCheckIcon, kFunctionality),
                      buildFeatureRow(kCheckIcon, kSharedData),
                      buildFeatureRow(kCheckIcon, kCloud),
                      buildFeatureRow(kCheckIcon, kFeatures),
                      SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8.0),
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.grey[200],
                                  foregroundColor: Colors.black87,
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 2,
                                ),
                                onPressed: () {
                                  Navigator.pushNamed(context, EnterpriseSetup.route);
                                },
                                child: Text(
                                  'Register an\nEnterprise',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8.0),
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Theme.of(context).primaryColor,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 2,
                                ),
                                onPressed: () {
                                  Navigator.pushNamed(context, LoginScreen.route);
                                },
                                child: Text(
                                  'Login to an\nEnterprise',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// BOC: showUniqueInfoDialog
/// PURPOSE: This method is used to show the dialog for the unique info.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [context] is the context of the screen.
Future<void> showUniqueInfoDialog(BuildContext context) async {
  bool showUniqueMessage = await LocalSharedPreference().getShowUniqueMessage();
  await showDialog(
    context: context,
    builder: (BuildContext context) {
      return Dialog(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: EdgeInsets.all(16),
                  color: Theme.of(context).primaryColor,
                  child: Row(
                    children: [
                      Icon(
                        Icons.local_grocery_store,
                        size: 24,
                        color: Colors.white,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Mark Field as Unique',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'Unique Value Field',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Icon(
                          Icons.warning,
                          color: Colors.yellow,
                        ),
                        SizedBox(height: 16),
                        Checkbox(
                          value: !showUniqueMessage,
                          onChanged: (value) async {
                            if (value != null && value == true) {
                              await LocalSharedPreference().setShowUniqueMessage(false);
                            }
                            Navigator.of(context, rootNavigator: true).pop();
                          },
                        ),
                      ],
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mark the field as unique to restrict duplicate entries.',
                            style: TextStyle(fontSize: 16),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Do not show this message again',
                            style: TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                ElevatedButton(
                    onPressed: () {
                      Navigator.of(context, rootNavigator: true).pop();
                    },
                    child: Text('OK'))
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// BOC: showScannerInfoDialog
/// PURPOSE: This method is used to show the dialog for the scanner info.
/// BY: Anurag Chauhan ON 22-04-2024
/// TASK ID: 148845
/// [context] is the context of the screen.
Future<void> showScannerInfoDialog(BuildContext context) async {
  bool showScannerMessage = await LocalSharedPreference().getShowScannerMessage();
  await showDialog(
    context: context,
    builder: (BuildContext context) {
      return Dialog(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: EdgeInsets.all(16),
                  color: Theme.of(context).primaryColor,
                  child: Row(
                    children: [
                      Icon(
                        Icons.local_grocery_store,
                        size: 24,
                        color: Colors.white,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Mark Field as Barcode',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'Scannable Field',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Icon(
                          Icons.warning,
                          color: Colors.yellow,
                        ),
                        SizedBox(height: 30),
                        Checkbox(
                          value: !showScannerMessage,
                          onChanged: (value) async {
                            if (value != null && value == true) {
                              await LocalSharedPreference().setShowScannerMessage(false);
                            }
                            Navigator.of(context, rootNavigator: true).pop();
                          },
                        ),
                      ],
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Mark the field as scannable to scan the barcode using text fields.',
                            style: TextStyle(fontSize: 16),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Do not show this message again',
                            style: TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                ElevatedButton(
                    onPressed: () {
                      Navigator.of(context, rootNavigator: true).pop();
                    },
                    child: Text('OK'))
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// BOC: generateMD5Hash
/// PURPOSE: This method is used to generate the MD5 hash.
/// BY: Anurag Chauhan ON 21-05-2024
/// TASK ID: 148845
/// [input] is the input string.
String generateMD5Hash(String input) {
  final bytes = utf8.encode(input); // Convert the input string to bytes
  final digest = md5.convert(bytes); // Compute the MD5 hash
  return digest.toString(); // Convert the digest to a hex string
}

/// BOC: Function to Extract Int from String
/// PURPOSE: This method is used to extract the integer from the string.
/// BY: Anurag Chauhan ON 22-05-2024
/// TASK ID: 148845
/// [input] is the input string.
int extractIntFromString(String input) {
  if(Platform.isAndroid) {
    return int.tryParse(input.replaceAll(RegExp(r'[^0-9]'), ''))?? 0;
  }
  else{
    if(input.toLowerCase().contains('three')){
      return 3;
    }
    else if(input.toLowerCase().contains('five')){
      return 5;

    }
    else if(input.toLowerCase().contains('ten')){
      return 10;
    }
    else if(input.toLowerCase().contains('fifteen')){
      return 15;
    }
    else if(input.toLowerCase().contains('twentyfive')){
      return 25;
    }
    else if(input.toLowerCase().contains('twenty')){
      return 20;
    }
    else if(input.toLowerCase().contains('thirtyfive')){
      return 35;
    }
    else if(input.toLowerCase().contains('thirty')){
      return 30;
    }
    else if(input.toLowerCase().contains('fifty')){
      return 50;
    }
    else if(input.toLowerCase().contains('seventyfive')){
      return 75;
    }
    else if(input.toLowerCase().contains('hundred')){
      return 100;
    }
  }
  return 0;
}

/// BOC: Function to encode the email.
/// PURPOSE: We need make the emails a key node in the Firebase for storing user details
/// BY: Anurag Chauhan ON 22-05-2024
String encodeEmail(String input) {
  final encodedEmail = input.replaceAll('.', ',');
  return encodedEmail;
}

Future<void> performLogout() async {
  LocalSharedPreference().setIsLoggedIn(false);
}

/// BOC: Function to generate random colors
/// PURPOSE: It is required for generating users list widget.
/// BY: Anurag Chauhan ON 22-05-2024
Color getColorFromUserName(String userName) {
  final int hash = userName.codeUnits.fold(0, (int hash, int char) => char + ((hash << 5) - hash));
  final Random random = Random(hash);
  return Color.fromARGB(
    255,
    random.nextInt(256),
    random.nextInt(256),
    random.nextInt(256),
  );
}



/// BOC: Function to show the users dialog.
/// PURPOSE: It will show the dialog to show the users that have access to sheet.
/// BY: Anurag Chauhan ON 22-05-2024
/// TASK ID: 148845
Future<void> showUsersDialog(BuildContext context, List<User> users) async {
  await showDialog(
    context: context,
    builder: (BuildContext context) {
      return Dialog(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: EdgeInsets.all(16),
                  color: Theme.of(context).primaryColor,
                  child: Row(
                    children: [
                      Icon(
                        Icons.supervised_user_circle_sharp,
                        size: 24,
                        color: Colors.white,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Users',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'The Sheet has been shared with these users.',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 16),
                for (int i = 0; i < users.length; i++)
                  ListTile(
                    leading: Icon(Icons.person),
                    title: Text(users[i].userName),
                    subtitle: Text(users[i].userType),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(context, rootNavigator: true).pop();
                      },
                      child: Text('CANCEL'),
                    ),
                    SizedBox(width: 16),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => AddUsers()));
                      },
                      child: Text('MANAGE USERS'),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// BOC: Method to show the Renew subscription dialog.
/// PURPOSE: It will show the dialog to renew the subscription.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
Future<bool> showSubscriptionDialog(BuildContext context, String userType) async {
  return (await showDialog(
        context: context,
        builder: (context) {
          return WillPopScope(
            onWillPop: () {
              return Future.value(false);
            },
            child: AlertDialog(
              title: Text('Subscription Expired'),
              content: userType.toLowerCase() == 'admin'
                  ? Text('Your subscription has expired. Please renew your subscription to continue using the app.')
                  : Text('Your subscription has expired. Please contact your admin to renew the subscription.'),
              actions: [
                TextButton(
                  onPressed: () {
                    LocalSharedPreference().setIsLoggedIn(false);
                    Navigator.of(context).pop(false);
                  },
                  child: Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: userType.toLowerCase() != 'admin'
                      ? () {
                          LocalSharedPreference().setIsLoggedIn(false);
                          Navigator.of(context).pop(false);
                        }
                      : () async {
                          final subProducts = await InAppBillingProvider().getSubs();
                          await Navigator.push(context, MaterialPageRoute(builder: (context) => SubscriptionPayment(products: subProducts)));
                          if (await LocalSharedPreference().getIsSubscribed()) Navigator.of(context).pop(true);
                        },
                  child: userType.toLowerCase() != 'admin' ? Text('Okay') : Text('Renew'),
                ),
              ],
            ),
          );
        },
      )) ??
      false;
}

/// BOC: Method to show the Loading dialog with a message.
/// PURPOSE: It will show the dialog with a loading indicator and a message.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
void showLoadingDialog(BuildContext context, String message){
  showDialog(
    context: context,
    barrierDismissible:false,
    builder: (context) {
      return WillPopScope(
        onWillPop: () { return Future.value(false);},
        child: AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text(message), // Replace with your localized string
            ],
          ),
        ),
      );
    },
  );
}

/// BOC: Method to show the dialog for the user to enter the sheet name.
/// PURPOSE: It will show the dialog for the user to enter the sheet name.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
void launchURL( String link ) async {
  final url = Uri.parse(link);
  if(await canLaunchUrl(url)){
    launchUrl(url);
  } else {
    throw 'Could not launch $url';
  }
}

/// BOC: Method to show the dialog for the user to enter the sheet name.
/// PURPOSE: It will show the dialog for the user to enter the sheet name.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
Future<void> showSettingsMenu(BuildContext context) async {
  await showMenu(
    context: context, 
    useRootNavigator: true, 
    position: RelativeRect.fromLTRB(800.0, 10.0, 10.0, 0.0),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    ),
    elevation: 8,
    color: Colors.white,
    items: [
      _buildPopupMenuItem(
        icon: Icons.help_outline,
        title: 'Help',
        onTap: () {
          launchURL("https://www.knowband.com/blog/b2s-help");
        },
      ),
      _buildPopupMenuItem(
        icon: Icons.attach_money,
        title: 'Pricing',
        onTap: () {
          launchURL("https://www.knowband.com/blog/b2s-pricing");
        },
      ),
      _buildPopupMenuItem(
        icon: Icons.settings,
        title: 'Settings',
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => SettingsPage()));
        },
      ),
      _buildPopupMenuItem(
        icon: Icons.share,
        title: 'Share',
        onTap: () {
          shareApp();
        },
      ),
      _buildPopupMenuItem(
        icon: Icons.star_rate,
        title: 'Rate the App',
        onTap: () {
          rateApp();
        },
      ),
      _buildPopupMenuItem(
        icon: Icons.info_outline,
        title: 'About Us',
        onTap: () {
          aboutUs(context);
        },
      ),
    ]
  );
}

PopupMenuItem _buildPopupMenuItem({
  required IconData icon,
  required String title,
  required VoidCallback onTap,
}) {
  return PopupMenuItem(
    child: Row(
      children: [
        Icon(
          icon,
          color: Colors.grey[800],
        ),
        SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            color: Colors.grey[800],
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
    onTap: onTap,
    value: title,
  );
}

/// BOC: Method to share the app.
/// PURPOSE: It will share the app.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
void shareApp() async {
  String message = 'Get the barcode app to read barcode into sheets ';
  message = message + 'https://play.google.com/store/apps/details?id=${(await PackageInfo.fromPlatform()).packageName}';
  Share.share(message);
}

/// BOC: Rate the app.
/// PURPOSE: It will rate the app.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
void rateApp() async {
  try{
    launchURL('market://details?id=${(await PackageInfo.fromPlatform()).packageName}');
  }
  catch(e) {
    launchURL("https://play.google.com/store/apps/details?id=${(await PackageInfo.fromPlatform()).packageName}");
  }
}

/// BOC: About Us
/// PURPOSE: It will show the dialog for the about us.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
/// [context] is the context of the screen.
void aboutUs(BuildContext context){
  showDialog(
    context: context, 
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: Theme.of(context).primaryColor,
            size: 24,
          ),
          SizedBox(width: 12),
          Text(
            'About Us',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).primaryColor,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Velocity Software Solution Pvt. Ltd.', 
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 20),
          Text(
            'For further queries, feel free to contact us at:',
            style: TextStyle(
              color: Colors.grey[700],
              fontSize: 14,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'support@velsof.com',
            style: TextStyle(
              color: Colors.blue[700],
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ],
      ),
      actions: [
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
          }, 
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).primaryColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          child: Text(
            'Okay',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
      actionsPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),
  );
}


/// BOC: Method to fetch the latitude and longitude.
/// PURPOSE: It will fetch the latitude and longitude.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
/// [type] is the type of the location.
Future<String> fetchLatLong(String type) async {
  // Request location permission
  var status = await Permission.location.request();

  if (status.isGranted) {
    // Check if location services are enabled
    bool isLocationServiceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!isLocationServiceEnabled) {
      return 'Location services are disabled.';
    }

    // Get the current position
    Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);

    if (type == 'Latitude') {
      return '${position.latitude}';
    } else if (type == 'Longitude') {
      return '${position.longitude}';
    } else {
      return 'Invalid type';
    }
  } else if (status.isDenied || status.isPermanentlyDenied) {
    return 'Permission Denied';
  } else {
    return 'Permission Error';
  }
}


/// BOC: To show dialog for the sheet created.
/// PURPOSE: It will show the dialog for the sheet created.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
showSheetCreatedDialog(BuildContext context, String sheetName, String sheetId) async {
  await showDialog(
    context: context,
    builder: (BuildContext context) {
      return WillPopScope(
        onWillPop: () async {
          Navigator.of(context).pop();
          Navigator.of(context).pop();
          return Future.value(true);
        },
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                Icons.check_circle,
                color: Theme.of(context).primaryColor,
                size: 24,
              ),
              SizedBox(width: 12),
              Text(
                'Success',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sheet',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[800],
                ),
              ),
              SizedBox(height: 4),
              Text(
                sheetName,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[900],
                ),
              ),
              SizedBox(height: 8),
              Text(
                '${sheetId == '-1' ? 'Created' : 'Updated'} successfully.',
                style: TextStyle(
                  fontSize: 16,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              child: Text(
                'OK',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
          actionsPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      );
    },
  );
}

/// BOC: Method to show dialog for the sheet name already exists.
/// PURPOSE: It will show the dialog for the sheet name already exists.
/// BY: Anurag Chauhan ON 03-06-2024
/// TASK ID: 148845
showSheetAlreadyExistsDialog(BuildContext context) async {
  await showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.amber[700],
              size: 24,
            ),
            SizedBox(width: 12),
            Text(
              'Duplicate Name',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.amber[800],
              ),
            ),
          ],
        ),
        content: Text(
          'A sheet with this name already exists. Please enter a different name.',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[800],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber[700],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: Text(
              'OK',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
        actionsPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      );
    },
  );
}

/// BOC: Method to show force update dialog.
/// PURPOSE: It will show the dialog for the force update.
/// BY: Anurag Chauhan ON 08-07-2024
/// TASK ID: 148845
/// [context] is the context of the screen.
showForceUpdateDialog(BuildContext context) async {
  await showDialog(
    context: context,
    builder: (BuildContext context) {
      return WillPopScope(
        onWillPop: () {
          return Future.value(false);
        },
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                Icons.system_update,
                color: Colors.blue[700],
                size: 24,
              ),
              SizedBox(width: 12),
              Text(
                'Update Required',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[800],
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'A new version of the app is available.',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Please update to continue using all features.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton.icon(
              onPressed: () async {
                launchURL('market://details?id=${(await PackageInfo.fromPlatform()).packageName}');
              },
              icon: Icon(Icons.download),
              label: Text(
                'Update Now',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[700],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          ],
          actionsPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      );
    },
  );
}

connectedToInternet() async {
  try {
    final result = await InternetAddress.lookup('google.com');
  if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
    return true;
  } else {
    return false;
    }
  } on SocketException catch (_) {
    return false;
  }
}


/// BOC: showCalculatedFieldModeDialog
/// PURPOSE: To show dialog for selecting mode (Normal Data Entry or Only Barcode Scanning) buttons
/// BY: Archit on 19-12-2025
/// Returns: 'normal' or 'scanning' or null if cancelled
Future<String?> showCalculatedFieldModeDialog(
    BuildContext context,
    String calculatedFieldName,
    int ruleValue,
    bool isSheetEmpty,
    ) async {
  return await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text(
          'Select Entry Mode',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'This sheet has a Calculated Field. Choose mode to open it:',
              style: TextStyle(fontSize: 14),
            ),
            SizedBox(height: 20),
            // Normal Data Entry Button
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop('normal');
              },
              icon: Icon(Icons.edit),
              label: Text('Normal Data Entry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Use this to open the form to add data in all the fields of the sheet.',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 20),
            // Only Barcode Scanning Button
            ElevatedButton.icon(
              onPressed: isSheetEmpty
                  ? null
                  : () {
                Navigator.of(context).pop('scanning');
              },
              icon: Icon(Icons.qr_code_scanner),
              label: Text('Only Barcode Scanning'),
              style: ElevatedButton.styleFrom(
                backgroundColor: isSheetEmpty ? Colors.grey : Colors.blue,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Use this to update the "$calculatedFieldName" column by "$ruleValue" on every scan. Only already existing barcodes can be scanned here.',
              style: TextStyle(
                fontSize: 12,
                color: isSheetEmpty ? Colors.grey[400] : Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            if (isSheetEmpty) ...[
              SizedBox(height: 8),
              Text(
                'This option is disabled because the sheet is empty.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.orange,
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(null);
            },
            child: Text('Cancel'),
          ),
        ],
      );
    },
  );
}

/// EOC : Common Methods