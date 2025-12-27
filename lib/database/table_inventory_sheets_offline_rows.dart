import 'package:sqflite/sqflite.dart';
import 'dynamic_tables.dart';

/// BOC: Table Inventory Sheets Offline Rows
/// PURPOSE: To store the Offline Rows of Inventory Sheets.
/// BY: Anurag Chauhan ON 19-04-2024
/// PM ID: -----

class TableInventorySheetsOfflineRows {
  static const String tableName = 'table_inventory_sheets_offline_rows';

  static Future<List<Map<String, dynamic>>> fetchSheetsByGoogleSheetId(Database database, String googleSheetId) async {
    List<Map<String, dynamic>> localList = [];
    try {
      localList = await database.rawQuery("SELECT * FROM $tableName WHERE google_sheet_id = ?", [googleSheetId]);
    } catch (e) {
      print("Error fetching sheets by Google Sheet ID: $e");
    }
    return localList;
  }

  static Future<List<int>> fetchRowIdsByGoogleSheetId(Database database, String googleSheetId) async {
    List<int> localList = [];
    try {
      List<Map<String, dynamic>> rows = await database.rawQuery("SELECT row_id FROM $tableName WHERE google_sheet_id = ?", [googleSheetId]);
      localList = rows.map<int>((row) => row['row_id']).toList();
    } catch (e) {
      print("Error fetching row IDs by Google Sheet ID: $e");
    }
    return localList;
  }

  static Future<void> deleteAllRecordsOfSheetById(Database database, String googleSheetId) async {
    try {
      await database.delete(tableName, where: 'google_sheet_id = ?', whereArgs: [googleSheetId]);
    } catch (e) {
      print("Error deleting all records of sheet by Google Sheet ID: $e");
    }
  }

  static Future<void> deleteAllRecordsOfSheetByIdAndRowId(Database database, String googleSheetId, int rowId) async {
    try {
      await database.delete(tableName, where: 'google_sheet_id = ? AND row_id = ?', whereArgs: [googleSheetId, rowId]);
    } catch (e) {
      print("Error deleting all records of sheet by Google Sheet ID and Row ID: $e");
    }
  }

  static Future<void> updateAllFormDataToDatabase(Database database, List<FieldIds> fieldIdsArrayList, String googleSheetId, int rowId) async {
    try {
      String rowData = fieldIdsArrayList.map((f) => f.fieldValue).join('@\#\$');
      await database.update(
        tableName,
        {'row_data': rowData},
        where: 'google_sheet_id = ? AND row_id = ?',
        whereArgs: [googleSheetId, rowId],
      );
    } catch (e) {
      print("Error updating all form data to database: $e");
    }
  }
}

/// EOC