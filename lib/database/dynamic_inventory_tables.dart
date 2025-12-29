import 'package:sqflite/sqflite.dart';

import 'dynamic_tables.dart';

/// BOC: Dynamic Inventory Tables
/// PURPOSE: This will be used create the inventory tables which will be mapped to Inventory Table Sheets and
/// it will store the names of columns for the Sheet created by the user.
/// BY: Anurag Chauhan ON 19-04-2024
/// TASK ID: 148845
class DynamicInventoryTables {
  // Create new table
  static Future<void> createTable(Database db ,String sheetId, List<int> columnIds) async {
    String tableName = 'Inventory_$sheetId';
    String query = 'CREATE TABLE $tableName ('
        '_id INTEGER PRIMARY KEY AUTOINCREMENT, ';

    for (int i = 0; i < columnIds.length; i++) {
      query += 'field_${columnIds[i]} TEXT';
      if (i != columnIds.length - 1) {
        query += ', ';
      }
      else {
        query += ')';
      }
    }

    await db.execute(query);
    print('Table created: $tableName');
  }

  static Future<void> createTableFromColumnNames(Database db ,String sheetId, List<String> columnNames) async {
    String tableName = 'Inventory_$sheetId';
    String query = 'CREATE TABLE $tableName ('
        '_id INTEGER PRIMARY KEY AUTOINCREMENT, ';
    int i=1;
    for(String columnName in columnNames) {
      if(columnName == "_id"){

      }
      else{
        columnName = "'${columnName.replaceAll("'", "''")}'";
        if(i== columnNames.length){
          query += '$columnName' + ')';
        }
        else{
          query += '$columnName, ';
        }
      }
      i++;
    }
    await db.execute(query);
  }

  // Add new column to table
  static Future<void> addNewColumn(Database db, String sheetId, int columnId) async {
    await db.execute('ALTER TABLE Inventory_$sheetId ADD COLUMN field_$columnId TEXT');
  }

  // drop column from table
  static Future<void> dropColumn(Database db, String sheetId, String colsToRemove) async {
    String tableName = 'Inventory_$sheetId';
    List<String> updatedTableColumns = await getTableColumns(db, tableName);

    updatedTableColumns.remove('field_$colsToRemove');
    String columnsSeparated = updatedTableColumns.join(', ');

    await db.execute('ALTER TABLE $tableName RENAME TO ${tableName}_old');
    await createTableFromColumnNames(db, sheetId, updatedTableColumns);

    await db.execute('INSERT INTO $tableName ($columnsSeparated) '
        'SELECT $columnsSeparated FROM ${tableName}_old');
    await db.execute('DROP TABLE ${tableName}_old');
  }

  // Insert data into table
  static Future<void> insertFormData(Database db, String sheetId, Map<String, dynamic> formData) async {
    await db.insert('Inventory_$sheetId', formData);
  }

  // Query data from table
  static Future<List<List<String>>> getAllRecords(Database db ,String sheetId) async {
    List<Map<String, dynamic>> result = await db.query('Inventory_$sheetId');
    List<List<String>> records = [];
    for (int i = 0; i < result.length; i++) {
      List<String> record = [];
      result[i].forEach((key, value) {
        if(value == null){
          value = '';
        }
        record.add(value.toString());
      });
      records.add(record);
    }
    return records;
  }

  // Get columns from table
  static Future<List<String>> getTableColumns(Database db, String tableName) async {
    List<Map<String, dynamic>> columnsInfo = await db.rawQuery('PRAGMA table_info($tableName)');
    List<String> columns = [];

    for (var columnInfo in columnsInfo) {
      String columnName = columnInfo['name'];
      columns.add(columnName);
    }

    return columns;
  }

  // insert all form data into table
  static Future<void> insertAllFormDataToDatabase(Database db, String sheetId, List<FieldIds> fieldIdsList) async {
    try {
      if (fieldIdsList.isEmpty) {
        print('Warning: Empty field IDs list for sheet $sheetId');
        return;
      }

      // Each fieldIdsList represents a single row with multiple columns
      // Create a map for a single row
      Map<String, dynamic> row = {};
      for (FieldIds field in fieldIdsList) {
        row['field_${field.columnId}'] = field.fieldValue;
      }

      await db.transaction((txn) async {
        try {
          await txn.insert('Inventory_$sheetId', row);
        } catch (e) {
          print('Error inserting row in sheet $sheetId: $e');
          print('Row data: $row');
          rethrow;
        }
      });
    } catch (e) {
      print('Error in insertAllFormDataToDatabase: $e');
      throw e; // Rethrow so the error can be handled by the caller
    }
  }

  // insert all form data to database copy - updated to use the same approach
  static Future<void> insertAllFormDataToDatabaseCopy(Database db, List<FieldIds> fieldIdsArrayList, String createdDateTime) async {
    try {
      if (fieldIdsArrayList.isEmpty) {
        print('Warning: Empty field IDs list');
        return;
      }
      
      String sheetId = fieldIdsArrayList[0].sheetId;
      
      // Each fieldIdsList represents a single row with multiple columns
      // Create a map for a single row
      Map<String, dynamic> row = {};
      for (FieldIds field in fieldIdsArrayList) {
        row['field_${field.columnId}'] = field.fieldValue;
      }
      
      await db.transaction((txn) async {
        try {
          await txn.insert('Inventory_$sheetId', row);
        } catch (e) {
          print('Error inserting row in sheet $sheetId: $e');
          print('Row data: $row');
          rethrow;
        }
      });
    } catch (e) {
      print('Error in insertAllFormDataToDatabaseCopy: $e');
      throw e; // Rethrow so the error can be handled by the caller
    }
  }

  // insert query
  static String insertQuery(List<FieldIds> fieldsIdsList ) {
    String sheetId = fieldsIdsList[0].sheetId;
    String query = 'INSERT INTO Inventory_$sheetId (';
    String queryValues = 'VALUES (';
    int i = 1;
    for (FieldIds fieldIds in fieldsIdsList) {
      String fieldValue;
      if (num.tryParse(fieldIds.fieldValue) != null) {
        fieldValue = fieldIds.fieldValue;
      } else {
        fieldValue = "'${fieldIds.fieldValue.replaceAll("'", "''")}'";
      }
      if (i == fieldsIdsList.length) {
        query += 'field_${fieldIds.columnId})';
        queryValues += "$fieldValue)";
      } else {
        query += 'field_${fieldIds.columnId}, ';
        queryValues += "$fieldValue, ";
      }
      i++;
    }
    return query + " " + queryValues;
  }

  static String insertBufferQuery(List<FieldIds> fieldsIdsList) {
    String sheetId = fieldsIdsList[0].sheetId;
    StringBuffer queryBuffer = StringBuffer('INSERT INTO Inventory_$sheetId (');
    StringBuffer queryValuesBuffer = StringBuffer('VALUES (');
    int i = 1;

    for (FieldIds fieldIds in fieldsIdsList) {
      String fieldValue;
      if (num.tryParse(fieldIds.fieldValue) != null) {
        fieldValue = fieldIds.fieldValue;
      } else {
        fieldValue = "'${fieldIds.fieldValue.replaceAll("'", "''")}'";
      }

      if (i == fieldsIdsList.length) {
        queryBuffer.write('field_${fieldIds.columnId})');
        queryValuesBuffer.write("$fieldValue)");
      } else {
        queryBuffer.write('field_${fieldIds.columnId}, ');
        queryValuesBuffer.write("$fieldValue, ");
      }
      i++;
    }

    return queryBuffer.toString() + " " + queryValuesBuffer.toString();
  }


  /// BOC: update all form data into table
  /// PURPOSE: Updated to use parameterized queries to prevent SQL injection
  /// MODIFIED BY: Code Review Fix ON 27-12-2025
  static Future<void> updateAllFormData(Database db, List<FieldIds> fieldIds, String fromID) async {
    await db.transaction((txn) async {
      String sheetId = fieldIds[0].sheetId;
      Map<String, dynamic> values = {};

      // Build values map for parameterized update
      for (FieldIds fieldId in fieldIds) {
        values['field_${fieldId.columnId}'] = fieldId.fieldValue;
      }

      // Use parameterized update to prevent SQL injection
      await txn.update(
        'Inventory_$sheetId',
        values,
        where: '_id = ?',
        whereArgs: [fromID],
      );
    });
  }
  /// EOC

  /// BOC: update query (DEPRECATED - kept for compatibility)
  /// DEPRECATED: This method is deprecated due to SQL injection risk. Use updateAllFormData instead.
  /// Use parameterized queries instead of string concatenation.
  @Deprecated('Use parameterized queries in updateAllFormData instead')
  static String updateQuery(List<FieldIds> fieldsIdsList, String formId) {
    String sheetId = fieldsIdsList[0].sheetId;
    String query = 'UPDATE Inventory_$sheetId SET ';
    int i = 1;
    for (FieldIds fieldIds in fieldsIdsList) {
      String fieldValue;
      if (num.tryParse(fieldIds.fieldValue) != null) {
        fieldValue = fieldIds.fieldValue;
      } else {
        fieldValue = "'${fieldIds.fieldValue.replaceAll("'", "''")}'";
      }
      if (i == fieldsIdsList.length) {
        query += 'field_${fieldIds.columnId} = $fieldValue';
      } else {
        query += 'field_${fieldIds.columnId} = $fieldValue, ';
      }
      i++;
    }
    query += ' WHERE _id = $formId';
    return query;
  }
  /// EOC

  // get last inserted from id
  static Future<int> getLastInsertedFormId(Database db, String sheetId) async {
    List<Map<String, dynamic>> result = await db.rawQuery('SELECT MAX(_id) as _id FROM Inventory_$sheetId');
    return result[0]['_id'];
  }

  // get All records count
  static Future<int> getAllRecordsCount(Database db, String sheetId) async {
    List<Map<String, dynamic>> result = await db.rawQuery('SELECT COUNT(*) as count FROM Inventory_$sheetId');
    return result[0]['count'];
  }

  // delete all records of form
  static Future<void> deleteAllRecords(Database db, String sheetId, String formID) async {
      print('Deleting form id: $formID');
      int result = await db.delete('Inventory_$sheetId', where: '_id = ?', whereArgs: [formID]);
      if (result == 0) {
        print('No records deleted');
    }
  }

  // delete sheet table
  static Future<void> deleteSheetTable(Database db, String sheetId) async {
    await db.execute('DROP TABLE Inventory_$sheetId');
  }

  // BOC: Fix for GitHub Issue #30 - SQL Injection Prevention
  // PURPOSE: Use parameterized inserts instead of string concatenation
  // BY: Claude Code on 29-12-2025

  // copyDataFromOldTable to new table - using parameterized inserts
  static Future<void> copyDataFromOldTable(Database db, String sheetName, List<String> newTableColumnNames, List<List<String>> allRecordsOfPreviousTable) async {
    // Validate sheetName contains only safe characters (alphanumeric and underscore)
    if (!RegExp(r'^[a-zA-Z_][a-zA-Z0-9_]*$').hasMatch(sheetName)) {
      throw ArgumentError('Invalid sheet name format');
    }

    await db.transaction((txn) async {
      for (List<String> record in allRecordsOfPreviousTable) {
        // Build column names (skip first which is _id)
        List<String> columnNames = [];
        List<dynamic> values = [];

        for (int i = 1; i < record.length && i < newTableColumnNames.length; i++) {
          columnNames.add(newTableColumnNames[i]);
          values.add(record[i]);
        }

        if (columnNames.isEmpty) continue;

        // Build parameterized query
        String columns = columnNames.join(', ');
        String placeholders = List.filled(values.length, '?').join(', ');

        await txn.rawInsert(
          'INSERT INTO $sheetName ($columns) VALUES ($placeholders)',
          values,
        );
      }
    });
  }

  // insert query for single row - DEPRECATED, use copyDataFromOldTable with parameterized queries
  @Deprecated('Use copyDataFromOldTable with parameterized queries instead')
  static String insertQueryForSingleRow(String sheetName, List<String> record, List<String> newTableColumnNames) {
    String query = 'INSERT INTO $sheetName (';
    String queryValues = "VALUES (";
    int i = 0;
    int k = 1;
    for (String rowValue in record) {
      if (i == 0) {
        //this is the id column
      } else {
        if (k == newTableColumnNames.length) {
          query += newTableColumnNames[i] + ')';
          queryValues += "'${rowValue.replaceAll("'", "''")}')";;
        } else {
          query += newTableColumnNames[i] + ', ';
          queryValues += "'${rowValue.replaceAll("'", "''")}', ";
        }
      }
      i++;
      k++;
    }
    return query + queryValues;
  }
  // EOC: Fix for GitHub Issue #30

  // insert single offline row
  static Future<void> insertSingleOfflineRow(Database db, String googleSheetId, int sheetId1, int rowId1, String rowData) async {
    await db.insert('table_inventory_sheets_offline_rows', {
      'google_sheet_id': googleSheetId,
      'sheet_id': sheetId1,
      'row_id': rowId1,
      'row_data': rowData
    });
  }

  // BOC: Fix for GitHub Issue #30 - SQL Injection Prevention
  // PURPOSE: Use parameterized query instead of string interpolation
  // BY: Claude Code on 29-12-2025
  static Future<String> getRecordsOfSheetOfColumn(Database db, String sheetId, String formId, String columnId) async {
    String valuesOfRow = '';
    // Validate columnId is numeric to prevent SQL injection in column name
    if (int.tryParse(columnId) == null) {
      throw ArgumentError('columnId must be numeric');
    }
    // Use parameterized query for formId
    List<Map<String, dynamic>> records = await db.rawQuery(
      'SELECT field_$columnId FROM Inventory_$sheetId WHERE _id = ?',
      [formId],
    );
    if (records.isNotEmpty) {
      if(records.first['field_$columnId'] != null) {
        valuesOfRow = records.first['field_$columnId'].toString();
      }
      else{
        valuesOfRow = '';
      }
    }
    return valuesOfRow;
  }
  // EOC: Fix for GitHub Issue #30

  //does contain this value
  static Future<bool> doesContainThisValue(Database db, String sheetId, String columnId, String value, String formId, bool isUpdate) async {
    String query = 'SELECT * FROM Inventory_$sheetId WHERE field_$columnId = ?';
    List<Map<String, dynamic>> records = await db.rawQuery(query, [value]);
    if (records.isNotEmpty) {
      if (isUpdate) {
        if (records.first['_id'].toString() == formId) {
          return false;
        }
      }
      return true;
    }
    return false;

  }
}

/// EOC
