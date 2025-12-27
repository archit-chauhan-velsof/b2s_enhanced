import 'dart:collection';
import 'package:barcodetosheet/database/table_inventory_sheets_column_type.dart';
import 'package:sqflite/sqflite.dart';

/// BOC: Table Inventory Sheets Columns
/// PURPOSE: To store the Column Name and Type with flags for Inventory Columns.
/// BY: Anurag Chauhan ON 19-04-2024
/// TASK ID: 148845
class TableInventorySheetsColumns {
  static const String tableName = 'table_inventory_sheets_columns';
  static const String _id = '_id';
  static const String sheet_id = 'sheet_id';
  static const String column_name = 'column_name';
  static const String column_type = 'column_type';
  static const String is_scannable = 'is_scannable';
  static const String is_unique = 'is_unique';
  static const String created_date = 'created_date';
  static const String modified_date = 'modified_date';
  //BOC: Adding constants for new columns in the table By Archit on 19-12-2025
  static const String calculation_rule = 'calculation_rule';
  static const String calculation_dep_column = 'calculation_dep_column';
  static const String calculation_frequency_column = 'calculation_frequency_column';

  static get getId => _id;
  //EOC: Adding constants for new columns in the table By Archit on 19-12-2025


  static Future<void> deleteAllRecordsOfColumnIdWithSheetId(Database database, String columnId, String sheetId) async {
    try {
      await database.delete(tableName, where: '$sheet_id = ? AND $_id = ?', whereArgs: [sheetId, columnId]);
    } catch (e) {
      print('Error deleting records: $e');
    }
  }

  static Future<void> deleteAllRecordsOfSheetId(Database database, String sheetId) async {
    try {
      await database.delete(tableName, where: '$sheet_id = ?', whereArgs: [sheetId]);
    } catch (e) {
      print('Error deleting records: $e');
    }
  }

  static Future<List<InventorySheetColumn>> fetchAllSheetColumnsOfSheet(Database database, String sheetId) async {
    List<Map<String, dynamic>> localList = [];
    try {
      localList = await database.rawQuery('SELECT * FROM $tableName WHERE $sheet_id = ?', [sheetId]);
    } catch (e) {
      print('Error fetching columns: $e');
    }
    List<InventorySheetColumn> columnList = localList.map((row) {
      return InventorySheetColumn(
        id: row[_id].toString(),
        columnName: row[column_name],
        columnType: row[column_type],
        isScannable: row[is_scannable] == '1' ? true : false,
        isUnique: row[is_unique] == '1' ? true : false,
        //BOC: Fetching  the new columns from the DB, By Archit on 19-12-205
        calculationRule: row[calculation_rule] ?? 0,
        calculationDepColumn: row[calculation_dep_column] ?? 0,
        calculationFrequencyColumn: row[calculation_frequency_column] ?? 0,
        //EOC: Fetching  the new columns from the DB, By Archit on 19-12-205
      );
    }).toList();
    return columnList;
  }

  static Future<int> getLastInsertedId(Database database) async {
    try {
      List<Map<String, dynamic>> result = await database.rawQuery('SELECT $_id FROM $tableName ORDER BY $_id DESC LIMIT 1');
      if (result.isNotEmpty) {
        return result.first[_id];
      }
    } catch (e) {
      print('Error getting last inserted ID: $e');
    }
    return 0;
  }

  static Future<List<int>> insertColumns(Database database, String sheetID, List<InventorySheetColumn> columnNames, HashMap<int, List<InventorySheetColumnType>?> columnTypeValues, String createdDateTime) async {
    List<int> insertedIds = [];
    int i=0;
    for (InventorySheetColumn columnName in columnNames) {
      try {
        // BOC: Updated the insert query, (included new columns in the query) by Archit on 19-12-2025
        int id = await database.rawInsert(
          '''
          INSERT INTO $tableName($sheet_id, $column_name, $column_type, $is_scannable, $is_unique, $calculation_rule, $calculation_dep_column, $calculation_frequency_column, $created_date, $modified_date)
          VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''',
          [
            sheetID,
            columnName.columnName,
            columnName.columnType,
            columnName.isScannable,
            columnName.isUnique,
            columnName.calculationRule ?? 0,
            columnName.calculationDepColumn ?? 0,
            columnName.calculationFrequencyColumn ?? 0,
            createdDateTime,
            createdDateTime,
          ],
        );
        // EOC: Updated the insert query, (included new columns in the query) by Archit on 19-12-2025
        insertedIds.add(id);
        if(columnTypeValues[i] != null){
          await TableInventorySheetsColumnType.insertColumnValues(database, id.toString(), columnTypeValues[i]!, createdDateTime);
        }
        i++;
      } catch (e) {
        print('Error inserting columns: $e');
      }
    }
    return insertedIds;
  }

  static Future<void> updateColumns(
      Database database, String sheetID, List<InventorySheetColumn> updatedColumnNamesArrayList, HashMap<int, List<InventorySheetColumnType>?> columnTypeValues, String modifiedDate) async {
    Batch batch = database.batch();
    for (InventorySheetColumn columnName in updatedColumnNamesArrayList) {
      batch.update(
          tableName,
          {
            column_name: columnName.columnName,
            column_type: columnName.columnType,
            is_scannable: columnName.isScannable,
            is_unique: columnName.isUnique,
            // BOC: Added new columns in update query, By Archit on 19-12-2025
            calculation_rule: columnName.calculationRule ?? 0,
            calculation_dep_column: columnName.calculationDepColumn ?? 0,
            calculation_frequency_column: columnName.calculationFrequencyColumn ?? 0,
            // EOC: Added new columns in update query, By Archit on 19-12-2025
            modified_date: modifiedDate,
          },
          where: '$_id = ? AND $sheet_id = ?',
          whereArgs: [columnName.id, sheetID]);
      if(columnTypeValues[updatedColumnNamesArrayList.indexOf(columnName)] != null){
        await TableInventorySheetsColumnType.insertColumnValues(database, sheetID.toString(), columnTypeValues[updatedColumnNamesArrayList.indexOf(columnName)]!, modifiedDate);
      }
    }
    try {
      await batch.commit(noResult: true);
    } catch (e) {
      print('Error updating columns: $e');
    }
  }

  static Future<String> getColumnTypeByColumnID(Database database, String sheetID, String columnID) async {
    try {
      List<Map<String, dynamic>> result =
          await database.rawQuery('SELECT $column_type FROM $tableName WHERE $_id = ? AND $sheet_id = ?', [columnID, sheetID]);
      if (result.isNotEmpty) {
        return result.first[column_type];
      }
    } catch (e) {
      print('Error getting column type: $e');
    }
    return '';
  }

  static Future<String> getColumnUniqueFeatureByColumnID(Database database, String sheetID, String columnID) async {
    try {
      List<Map<String, dynamic>> result =
          await database.rawQuery('SELECT $is_unique FROM $tableName WHERE $_id = ? AND $sheet_id = ?', [columnID, sheetID]);
      if (result.isNotEmpty) {
        return result.first[is_unique];
      }
    } catch (e) {
      print('Error getting column unique feature: $e');
    }
    return '';
  }

  /// BOC: Check if sheet has calculated field
  /// PURPOSE: To check if the sheet has any column with calculation_rule != 0 i.e. calculated field
  /// BY: Archit on 19-12-2025
  static Future<bool> hasCalculatedField(Database database, String sheetID) async {
    try {
      List<Map<String, dynamic>> result = await database.rawQuery(
          'SELECT COUNT(*) as count FROM $tableName WHERE $sheet_id = ? AND $calculation_rule != 0',
          [sheetID]
      );
      if (result.isNotEmpty) {
        return (result.first['count'] as int) > 0;
      }
    } catch (e) {
      print('Error checking calculated field: $e');
    }
    return false;
  }

  /// BOC: Get calculated field column data
  /// PURPOSE: To get the calculated field column, rule and its dependent column id
  /// BY: Archit on 19-12-2025
  static Future<Map<String, dynamic>?> getCalculatedFieldInfo(Database database, String sheetId) async {
    try {
      List<Map<String, dynamic>> result = await database.rawQuery(
          'SELECT $_id, $column_name, $calculation_rule, $calculation_dep_column FROM $tableName WHERE $sheet_id = ? AND $calculation_rule != 0 LIMIT 1',
          [sheetId]
      );
      if (result.isNotEmpty) {
        return result.first;
      }
    } catch (e) {
      print('Error getting calculated field info: $e');
    }
    return null;
  }
}
/// EOC

class InventorySheetColumn {
  final String id;
  final String columnName;
  final String columnType;
  final bool isScannable;
  final bool isUnique;
  // BOC: Adding attributes for new columns in inventory sheet DB by Archit on 19-12-2025
  final int calculationRule;
  final int calculationDepColumn;
  final int calculationFrequencyColumn;
  // EOC: Adding attributes for new columns in inventory sheet DB by Archit on 19-12-2025

  InventorySheetColumn({required this.id, required this.columnName, required this.columnType, required this.isScannable, required this.isUnique,this.calculationRule = 0,this.calculationDepColumn = 0,this.calculationFrequencyColumn = 0});
}
