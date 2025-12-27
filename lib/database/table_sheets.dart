import 'package:sqflite/sqflite.dart';
import '../model/standard/sheets.dart';

/// BOC: Table Sheets
/// PURPOSE: This table will be used to store Standard Sheets in the DB and help performing insertion, deletion
/// and modification of the Sheets for the Standard Users.
/// BY: Anurag Chauhan ON 19-04-2024
/// TASK ID: 148845

class TableSheets {
  static const String tableName = 'table_sheets';
  static const String columnId = '_id';
  static const String columnName = 'sheet_name';
  static const String columnCreatedDate = 'created_date';
  static const String columnModifiedDate = 'modified_date';

  static Future<int> deleteAllRecords(Database db) async {
    return await db.delete(tableName);
  }

  static Future<void> deleteAllRecordsOfSheet(Database db, String sheetId) async {
    await db.delete(
      tableName,
      where: '$columnId = ?',
      whereArgs: [sheetId],
    );
  }

  static Future<List<Sheets>> fetchAllSheets(Database db, {int? limit}) async {
    String query = 'SELECT * FROM $tableName ORDER BY $columnId DESC';
    if (limit != null) {
      query += ' LIMIT $limit';
    }

    List<Map<String, dynamic>> result = await db.rawQuery(query);
    print(result.toString());
    List<Sheets> sheets = result.map((row) => Sheets.fromMap(row)).toList();

    return sheets;
  }

  static Future<void> insertNewSheet(Database db, String sheetName, String createdDateTime) async {
    await db.insert(
      tableName,
      {
        columnName: sheetName.trim(),
        columnCreatedDate: createdDateTime,
        columnModifiedDate: createdDateTime,
      },
    );
  }

  static Future<int> getLastInsertedId(Database db) async {
    List<Map<String, dynamic>> results = await db.rawQuery(
      'SELECT $columnId FROM $tableName ORDER BY $columnId DESC LIMIT 1',
    );
    if (results.isNotEmpty) {
      return results.first[columnId];
    }
    return 0;
  }

  static Future<void> updateSheetName(Database db, String sheetID, String updatedSheetName, String modifiedDate) async {
    await db.update(
      tableName,
      {
        columnName: updatedSheetName.trim(),
        columnModifiedDate: modifiedDate,
      },
      where: '$columnId = ?',
      whereArgs: [sheetID],
    );
  }

  static Future<bool> checkSheetExistWithSameName(Database db, String sheetName) async {
    List<Map<String, dynamic>> results = await db.query(
      tableName,
      where: '$columnName = ?',
      whereArgs: [sheetName.trim()],
    );
    return results.isNotEmpty;
  }
}

/// EOC