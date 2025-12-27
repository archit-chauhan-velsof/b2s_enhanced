import 'package:sqflite/sqflite.dart';

/// BOC: Table Inventory Sheets Column Type
/// PURPOSE: To store the Column Type and Value with flags for Inventory Columns.
/// BY: Anurag Chauhan ON 19-04-2024
/// PM ID: 148845

class TableInventorySheetsColumnType {
  static const String tableName = 'table_inventory_sheets_columns_type';
  static const String colId = '_id';
  static const String colColumnId = 'column_id';
  static const String colColumnValue = 'column_value';
  static const String colIsDefault = 'isDefault';
  static const String colUpdateFlag = 'update_flag';
  static const String colCreatedDate = 'created_date';
  static const String colModifiedDate = 'modified_date';

  // Insert column values into the database
  static Future<void> insertColumnValues(
    Database db,
    String columnID,
    List<InventorySheetColumnType> columnNames,
    String createdDateTime,
  ) async {
for (InventorySheetColumnType column in columnNames) {
      print('Column ID: $columnID');
      print('Column Value: ${column.columnValue}');
      await db.insert(tableName, {
        colColumnId: columnID,
        colColumnValue: column.columnValue,
        colIsDefault: column.isDefault ? '1' : '0',
        colCreatedDate: createdDateTime,
        colModifiedDate: createdDateTime,
        colUpdateFlag: '0',
      });
    }
  }

  // Get the last inserted ID from the database
  static Future<int> getLastInsertedId(Database db) async {
    List<Map<String, dynamic>> result = await db.rawQuery('SELECT $colId FROM $tableName ORDER BY $colId DESC LIMIT 1');
    if (result.isNotEmpty) {
      return result.first[colId] ?? 0;
    }
    return 0;
  }

  // Fetch all values of a column by ID
  static Future<List<InventorySheetColumnType>> fetchAllValuesOfColumnByID(
    Database db,
    String columnID,
  ) async {
    List<Map<String, dynamic>> result = await db.rawQuery('SELECT * FROM $tableName WHERE $colColumnId = ?', [columnID]);
    return List.generate(result.length, (index) {
      return InventorySheetColumnType(
        id: result[index][colId].toString(),
        columnId: result[index][colColumnId].toString(),
        columnValue: result[index][colColumnValue].toString(),
        isDefault: result[index][colIsDefault] == '1' ? true : false,
        createdDate: result[index][colCreatedDate].toString(),
        modifiedDate: result[index][colModifiedDate].toString(),
        updateFlag: result[index][colUpdateFlag].toString(),
      );
    });
  }

  // Delete all records of a column ID
  static Future<void> deleteAllRecordsOfColumnID(Database db, String columnID) async {
    await db.delete(tableName, where: '$colColumnId = ?', whereArgs: [columnID]);
  }

}

// EOC: Table Inventory Sheets Column Type

// Model class for inventory_sheet_column_type.dart
class InventorySheetColumnType {
  final String id;
  final String columnId;
  final String columnValue;
  final bool isDefault;
  final String updateFlag;
  final String createdDate;
  final String modifiedDate;

  InventorySheetColumnType({
    required this.id,
    required this.columnId,
    required this.columnValue,
    required this.isDefault,
    required this.createdDate,
    required this.modifiedDate,
    required this.updateFlag,
  });

  factory InventorySheetColumnType.fromJson(Map<String, dynamic> json) {
    return InventorySheetColumnType(
      id: json['id'] ?? '',
      columnId: json['column_id'] ?? '',
      columnValue: json['column_value'] ?? '',
      isDefault: json['isDefault'] ?? '',
      createdDate: json['created_date'] ?? '',
      modifiedDate: json['modified_date'] ?? '',
      updateFlag: json['update_flag'] ?? '',
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'column_id': columnId,
      'column_value': columnValue,
      'isDefault': isDefault,
      'update_flag': updateFlag,
      'created_date': createdDate,
      'modified_date': modifiedDate,
    };
  }
}
