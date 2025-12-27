import 'package:barcodetosheet/database/dynamic_inventory_tables.dart';
import 'package:barcodetosheet/database/table_inventory_sheets_columns.dart';
import 'package:flutter/material.dart';
import 'package:barcodetosheet/database/database_helper.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:sqflite/sqflite.dart';
import '../database/table_inventory_sheets.dart';
import '../model/standard/sheets.dart';


/// BOC: Sheets List Provider
/// PURPOSE: This provider is used to fetch the list of Sheets created by the user.
/// BY: Anurag Chauhan ON 23-04-2024
/// TASK ID: 148845
class InventorySheetsListProvider extends ChangeNotifier {
  late Database _db;
  List<Sheets> _sheetsList = [];
  bool _isLoading = false;

  List<Sheets> get sheetsList => _sheetsList;
  bool get isLoading => _isLoading;

  InventorySheetsListProvider() {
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
      _sheetsList = await TableInventorySheets.fetchAllSheets(_db, 'all');
    } catch (e, stackTrac) {
      print('Error fetching sheets: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteSheet(int sheetId) async {
    try {
      await TableInventorySheets.deleteAllRecordsOfSheet(_db, sheetId);
      await TableInventorySheetsColumns.deleteAllRecordsOfSheetId(_db, sheetId.toString());
      await DynamicInventoryTables.deleteSheetTable(_db, sheetId.toString());
      await _fetchSheets();
    } catch (e, stackTrace) {
      print('Error deleting sheet: $e');
      Sentry.captureException(e, stackTrace: stackTrace);
    }
  }
}

/// EOC