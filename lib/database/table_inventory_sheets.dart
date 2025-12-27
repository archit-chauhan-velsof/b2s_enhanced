import 'package:sqflite/sqflite.dart';
import '../model/standard/sheets.dart';

/// BOC: Table Inventory Sheets
/// PURPOSE: This will used store the details of the Sheets created in the Pro+ section.
/// BY: Anurag Chauhan ON 19-04-2024
/// TASK ID: 148845
class TableInventorySheets {
  static const String tableName = 'table_inventory_sheets';
  static const String colId = '_id';
  static const String colSheetName = 'sheet_name';
  static const String colCreatedDate = 'created_date';
  static const String colModifiedDate = 'modified_date';
  static const String colGoogleSheetId = 'google_sheet_id';

  /// BOC: Delete All Records
  /// PURPOSE: To delete all the records from the table.
  /// BY: Anurag Chauhan ON 19-04-2024
  /// TASK ID: 148845
  /// [db] Database: Database instance to create the table.
  static Future<int> deleteAllRecords(Database db) async {
    return await db.delete(tableName);
  }

  /// BOC: Delete All Records of Sheet
  /// PURPOSE: To delete all the records of the sheet.
  /// BY: Anurag Chauhan ON 19-04-2024
  /// TASK ID: 148845
  /// [db] Database: Database instance to create the table.
  /// [sheetId] int: Id of the sheet to delete.
  static Future<void> deleteAllRecordsOfSheet(Database db, int sheetId) async {
    await db.delete(tableName, where: '$colId = ?', whereArgs: [sheetId]);
  }

  /// BOC: Fetch All Sheets
  /// PURPOSE: To fetch all the sheets from the table.
  /// BY: Anurag Chauhan ON 19-04-2024
  /// TASK ID: 148845
  /// [db] Database: Database instance to create the table.
  /// [limit] String: Limit to fetch the records.
  /// [return] Future<List<Sheets>>: List of Sheets.
  static Future<List<Sheets>> fetchAllSheets(Database db, String limit) async {
    String query;
    if (limit.toLowerCase() == 'all') {
      query = 'SELECT * FROM $tableName ORDER BY $colId DESC';
    } else {
      int limitValue = int.tryParse(limit) ?? 0;
      query = 'SELECT * FROM $tableName ORDER BY $colId DESC LIMIT $limitValue';
    }
    List<Map<String, dynamic>> result = await db.rawQuery(query);
    List<Sheets> sheets = result.map((row) => Sheets.fromMap(row)).toList();
    return sheets;
  }


  /// BOC: Insert New Sheet
  /// PURPOSE: To insert a new sheet in the table.
  /// BY: Anurag Chauhan ON 19-04-2024
  /// TASK ID: 148845
  /// [db] Database: Database instance to create the table.
  /// [sheetName] String: Name of the sheet.
  /// [createdDateTime] String: Created Date Time.
  /// [googleSheetId] String: Google Sheet Id.
  static Future<void> insertNewSheet(Database db, String sheetName, String createdDateTime, String? googleSheetId) async {
    await db.insert(tableName, {
      colSheetName: sheetName,
      colCreatedDate: createdDateTime,
      colModifiedDate: createdDateTime,
      colGoogleSheetId: googleSheetId,
    });
  }

  /// BOC: Get Last Inserted Id
  /// PURPOSE: To get the last inserted id from the table.
  /// BY: Anurag Chauhan ON 19-04-2024
  /// TASK ID: 148845
  /// [db] Database: Database instance to create the table.
  /// [return] Future<int>: Last inserted id.
  static Future<int> getLastInsertedId(Database db) async {
    List<Map<String, dynamic>> result = await db.rawQuery('SELECT $colId FROM $tableName ORDER BY $colId DESC LIMIT 1');
    if (result.isNotEmpty) {
      return result.first[colId];
    }
    return 0;
  }

  /// BOC: Update Sheet Name
  /// PURPOSE: To update the sheet name.
  /// BY: Anurag Chauhan ON 19-04-2024
  /// TASK ID: 148845
  /// [db] Database: Database instance to create the table.
  /// [sheetId] int: Id of the sheet to update.
  /// [updatedSheetName] String: Updated Sheet Name.
  /// [modifiedDate] String: Modified Date.
  static Future<void> updateSheetName(Database db, int sheetId, String updatedSheetName, String modifiedDate) async {
    await db.update(
      tableName,
      {colSheetName: updatedSheetName, colModifiedDate: modifiedDate},
      where: '$colId = ?',
      whereArgs: [sheetId],
    );
  }

  /// BOC: Check Sheet Exist With Same Name
  /// PURPOSE: To check if the sheet exist with the same name.
  /// BY: Anurag Chauhan ON 19-04-2024
  /// TASK ID: 148845
  /// [db] Database: Database instance to create the table.
  /// [sheetName] String: Name of the sheet.
  static Future<bool> checkSheetExistWithSameName(Database db, String sheetName) async {
    List<Map<String, dynamic>> result = await db.query(
      tableName,
      where: '$colSheetName = ?',
      whereArgs: [sheetName],
    );
    return result.isNotEmpty;
  }
}

/// EOC