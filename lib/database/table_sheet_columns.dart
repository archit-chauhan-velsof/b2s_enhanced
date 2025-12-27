import 'package:sqflite/sqflite.dart';
import '../model/standard/sheet_columns.dart';

/// BOC: Table Sheet Columns
/// PURPOSE: To add, update, delete and fetch the columns of a sheet.
/// BY: Anurag Chauhan ON 19-04-2024
/// TASK ID: 148845
class TableSheetColumns {
  static const String table_name = 'table_sheet_columns';
  static const String column_id = '_id';
  static const String sheet_id = 'sheet_id';
  static const String column_name = 'column_name';
  static const String created_date = 'created_date';
  static const String modified_date = 'modified_date';

  static Future<int> deleteAllRecords(Database db) async {
    return await db.delete(table_name);
  }


  // delete all records of column id with sheet id
  static Future<void> deleteAllRecordsOfColumnIdWithSheetId(Database db, String columnId, String sheetId) async {
    await db.delete(
      table_name,
      where: '$sheet_id = ? AND $column_id = ?',
      whereArgs: [sheetId, columnId],
    );
  }

  static Future<void> deleteAllRecordsOfSheetId(Database db, String sheetId) async {
    await db.delete(
      table_name,
      where: '$sheet_id = ?',
      whereArgs: [sheetId],
    );
  }

  static Future<List<SheetColumns>> fetchAllSheetColumnsOfSheet(Database db, String sheetId) async {
    List<SheetColumns> localList = [];
    List<Map<String, dynamic>> result = await db.query(
      table_name,
      where: '$sheet_id = ?',
      whereArgs: [sheetId],
    );
    if (result.isNotEmpty) {
      result.forEach((row) {
        SheetColumns item = SheetColumns(
          id: row[column_id].toString(),
          sheetId: row[sheet_id].toString(),
          columnName: row[column_name],
          createdDate: row[created_date],
          modifiedDate: row[modified_date],
        );
        localList.add(item);
      });
    }
    return localList;
  }

  static Future<List<int>> insertColumns(Database db, String sheetID, List<String> columnNames, String createdDateTime) async {
    const tableName = 'table_sheet_columns';
    List<int> columnIdsCreated = [];

    await db.transaction((txn) async {
      for (String columnName in columnNames) {
        final query = '''
        INSERT INTO $tableName (sheet_id, column_name, created_date, modified_date)
        VALUES (?, ?, ?, ?)
      ''';

        final insertResult = await txn.rawInsert(query, [
          sheetID,
          columnName.replaceAll("'", "''"), // Escape single quotes in column name
          createdDateTime,
          createdDateTime,
        ]);

        // Get the last inserted row ID (column _id)
        columnIdsCreated.add(insertResult);
      }
    });

    return columnIdsCreated;
  }

  static Future<int> getLastInsertedId(Database db) async {
    List<Map<String, dynamic>> result = await db.rawQuery(
      'SELECT $column_id FROM $table_name ORDER BY $column_id DESC LIMIT 1',
    );
    if (result.isNotEmpty) {
      return result.first[column_id];
    }
    return 0;
  }

  static Future<void> updateColumns(Database db, String sheetID, List<String> updatedColumnNames, List<String> columnIds, String modifiedDate) async {
    await db.transaction((txn) async {
      for (int i = 0; i < updatedColumnNames.length; i++) {
        String query = "UPDATE $table_name "
            "SET $column_name = '${updatedColumnNames[i].replaceAll("'", "''")}', $modified_date = '$modifiedDate' "
            "WHERE $column_id = '${columnIds[i]}' AND $sheet_id = '$sheetID'";
        await txn.rawUpdate(query);
      }
    });
  }

  static Future<void> updateSingleColumn(
      Database db, String sheetID, String updatedColumnName, String updatedColumnNameColumnId, String modifiedDate) async {
    String query = "UPDATE $table_name "
        "SET $column_name = '${updatedColumnName.replaceAll("'", "''")}', $modified_date = '$modifiedDate' "
        "WHERE $column_id = '$updatedColumnNameColumnId' AND $sheet_id = '$sheetID'";
    await db.rawUpdate(query);
  }
}

/// EOC: Table Sheet Columns
