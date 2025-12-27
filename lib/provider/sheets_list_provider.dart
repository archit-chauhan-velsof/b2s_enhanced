import 'package:flutter/material.dart';
import 'package:barcodetosheet/database/table_sheets.dart';
import 'package:barcodetosheet/database/database_helper.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:sqflite/sqflite.dart';
import '../database/dynamic_tables.dart';
import '../database/table_sheet_columns.dart';
import '../model/standard/sheets.dart';


/// BOC: Sheets List Provider
/// PURPOSE: This provider is used to fetch the list of Sheets created by the user.
/// BY: Anurag Chauhan ON 23-04-2024
/// TASK ID: 148845
class SheetsListProvider extends ChangeNotifier {
  late Database _db;
  List<Sheets> _sheetsList = [];
  bool _isLoading = false;

  List<Sheets> get sheetsList => _sheetsList;
  bool get isLoading => _isLoading;

  SheetsListProvider() {
    _initialize();
  }

  Future<void> fetchSheets() async {
    await _fetchSheets();
  }

  Future<void> _initialize() async {
    _db = (await DatabaseHelper().database)!;
    _fetchSheets();
  }

  Future<void> _fetchSheets() async {
    try {
      _isLoading = true;
      notifyListeners();
      _sheetsList = await TableSheets.fetchAllSheets(_db);
    } catch (e, stackTrace) {
      print('Error fetching sheets: $e');
      Sentry.captureException(e, stackTrace: stackTrace);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteSheet(int sheetId) async {
    await TableSheets.deleteAllRecordsOfSheet(_db, sheetId.toString());
    await TableSheetColumns.deleteAllRecordsOfSheetId(_db, sheetId.toString());
    await DynamicTables.deleteSheetTable(_db, sheetId.toString());
    await _fetchSheets();
  }
}

/// EOC