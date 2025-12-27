import 'package:sqflite/sqflite.dart';

/// BOC: Dynamic tables
/// PURPOSE: To store the column names of the Sheets created for the Standard Users. The tables created the by this
/// will be mapped to sheets created by the users.
/// BY: Anurag Chauhan ON 17-04-2024
/// TASK ID: 148845
class DynamicTables {
  /// BOC: Create a new table for the sheet
  /// PURPOSE: To create a new table for the sheet with the column IDs created.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [sheetId] - Id of the sheet
  /// [columnIds] - List of column IDs
  /// [createdDateTime] - Created date time of the sheet
  static Future<void> createTable(Database db, String sheetId, List<int> columnIds, String createdDateTime) async {
    String tableName = 'Sheet_$sheetId';
    String query = 'CREATE TABLE $tableName ('
        '_id INTEGER PRIMARY KEY AUTOINCREMENT, ';

    for (int i = 0; i < columnIds.length; i++) {
      query += 'field_${columnIds[i]} TEXT';
      if (i != columnIds.length - 1) {
        query += ', ';
      }
    }
    query += ')';
    await db.execute(query);
  }

  /// BOC: Create a new table for the sheet
  /// PURPOSE: To create a new table for the sheet with the column names created.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [sheetId] - Id of the sheet
  /// [columnNames] - List of column names
  static Future<void> createTableFromColumnNames(Database db, String sheetId, List<String> columnNames) async {
    String tableName = 'Sheet_$sheetId';
    String query = 'CREATE TABLE $tableName ('
        '_id INTEGER PRIMARY KEY AUTOINCREMENT, ';

    for (int i = 0; i < columnNames.length; i++) {
      if (columnNames[i].toLowerCase() != '_id') {
        query += '${columnNames[i]} TEXT';
        if (i != columnNames.length - 1) {
          query += ', ';
        }
      }
    }

    query += ')';
    await db.execute(query);
  }

  /// BOC: Add new column to the table
  /// PURPOSE: To add a new column to the table of the sheet.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [sheetId] - Id of the sheet
  /// [columnId] - Id of the column
  static Future<void> addNewColumn(Database db, String sheetId, int columnId) async {
    String tableName = 'Sheet_$sheetId';
    String query = 'ALTER TABLE $tableName ADD COLUMN field_$columnId TEXT';
    await db.execute(query);
  }

  /// BOC: Drop column from the table
  /// PURPOSE: To drop a column from the table of the sheet.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [sheetId] - Id of the sheet
  /// [colsToRemove] - Column name to remove
  static Future<void> dropColumn(Database db, String sheetId, String colsToRemove) async {
    String tableName = 'Sheet_$sheetId';
    List<String> updatedTableColumns = await getTableColumns(db, tableName);

    updatedTableColumns.remove('field_$colsToRemove');
    String columnsSeparated = updatedTableColumns.join(', ');

    await db.execute('ALTER TABLE $tableName RENAME TO ${tableName}_old');
    await createTableFromColumnNames(db, sheetId, updatedTableColumns);

    await db.execute('INSERT INTO $tableName ($columnsSeparated) '
        'SELECT $columnsSeparated FROM ${tableName}_old');
    await db.execute('DROP TABLE ${tableName}_old');
  }

  /// BOC: Get table columns
  /// PURPOSE: To get the columns of the table.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [tableName] - Name of the table
  /// RETURN: List of columns
  static Future<List<String>> getTableColumns(Database db, String tableName) async {
    List<Map<String, dynamic>> columnsInfo = await db.rawQuery('PRAGMA table_info($tableName)');
    List<String> columns = [];
    for (var columnInfo in columnsInfo) {
      String columnName = columnInfo['name'];
      columns.add(columnName);
    }
    return columns;
  }

  /// BOC: Insert all form data to database
  /// PURPOSE: To insert all the form data to the database.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [fieldIdsArrayList] - List of FieldIds
  /// [createdDateTime] - Created date time of the form
  static Future<void> insertAllFormDataToDatabase(Database db, List<FieldIds> fieldIdsArrayList, String createdDateTime) async {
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
          await txn.insert('Sheet_$sheetId', row);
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

  /// BOC: Insert query
  /// PURPOSE: To create the insert query for the form data.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [fieldIdsArrayList] - List of FieldIds
  /// [createDateTime] - Created date time of the form
  /// RETURN: Insert query
  static String insertQuery(List<FieldIds> fieldIdsArrayList, String createDateTime) {
    String tableName = 'Sheet_${fieldIdsArrayList.first.sheetId}';
    String query = 'INSERT INTO $tableName (';
    String queryValues = "VALUES (";
    int i = 1;
    for (FieldIds fieldIds in fieldIdsArrayList) {
      String fieldValue;
      // Check if the fieldValue is numeric
      if (num.tryParse(fieldIds.fieldValue) != null) {
        // Numeric value, use as is
        fieldValue = fieldIds.fieldValue;
      } else {
        // String value, escape and enclose in single quotes
        fieldValue = "'${fieldIds.fieldValue.replaceAll("'", "''")}'";
      }
      if (i == fieldIdsArrayList.length) {
        query += "field_${fieldIds.columnId.toString()})";
        queryValues += "$fieldValue);";
      } else {
        query += "field_${fieldIds.columnId.toString()},";
        queryValues += "$fieldValue,";
      }
      i++;
    }
    return query + " " + queryValues;
  }

  /// BOC: Update all form data to database
  /// PURPOSE: To update all the form data to the database.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [fieldIdsArrayList] - List of FieldIds
  /// [createdDateTime] - Created date time of the form
  /// [formId] - Id of the form
  static Future<void> updateAllFormDataToDatabase(Database db, List<FieldIds> fieldIdsArrayList, String createdDateTime, String formId) async {
    List<String> columnNames = await getTableColumns(db, 'Sheet_${fieldIdsArrayList.first.sheetId}');
    db.transaction((txn) async {
      String query = updateQuery(db, fieldIdsArrayList, formId, columnNames);
      print(query);
      await txn.execute(query);
    });
  }

  /// BOC: Update query
  /// PURPOSE: To create the update query for the form data.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [fieldIdsArrayList] - List of FieldIds
  /// [formId] - Id of the form
  /// [columnNames] - List of column names
  /// RETURN: Update query
  static String updateQuery(Database db, List<FieldIds> fieldIdsArrayList, String formId, List<String> columnNames) {
    String tableName = 'Sheet_${fieldIdsArrayList.first.sheetId}';
    String query = 'UPDATE $tableName SET ';
    String queryValues = "VALUES (";
    int i = 1;
    for (FieldIds fieldIds in fieldIdsArrayList) {
      String fieldValue;
      // Check if the fieldValue is numeric
      if (num.tryParse(fieldIds.fieldValue) != null) {
        // Numeric value, use as is
        fieldValue = fieldIds.fieldValue;
      } else {
        // String value, escape and enclose in single quotes
        fieldValue = "'${fieldIds.fieldValue.replaceAll("'", "''")}'";
      }

      if (i == fieldIdsArrayList.length) {
        query += "${columnNames[i]} = $fieldValue" + "";
        query += " WHERE _id = '$formId';";
      } else {
        query += "${columnNames[i]} = $fieldValue, ";
      }
      i++;
    }
    return query + " " + queryValues;
  }

  /// BOC: Get last inserted form id
  /// PURPOSE: To get the last inserted form id.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [sheetId] - Id of the sheet
  /// RETURN: Last inserted form id
  static Future<int> getLastInsertedFormId(Database db, String sheetId) async {
    String tableName = 'Sheet_$sheetId';
    List<Map<String, dynamic>> result = await db.rawQuery('SELECT _id FROM $tableName ORDER BY _id DESC LIMIT 1');
    if (result.isNotEmpty) {
      return result.first['_id'];
    }
    return 0; // Default value if no result
  }

  /// BOC: Get all records of sheet
  /// PURPOSE: To get all the records of the sheet.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [sheetId] - Id of the sheet
  /// RETURN: List of all records of the sheet
  static Future<List<List<String>>> getAllRecordsOfSheet(Database db, String sheetId) async {
    String tableName = 'Sheet_$sheetId';
    List<Map<String, dynamic>> records = await db.rawQuery('SELECT * FROM $tableName');
    List<List<String>> mainArrayList = [];
    for (var record in records) {
      List<String> row = [];
      record.forEach((key, value) {
        if(value != null)
        row.add(value.toString());
        else
          row.add('');
      });
      mainArrayList.add(row);
    }
    return mainArrayList;
  }

  /// BOC: Delete all records of form
  /// PURPOSE: To delete all the records of the form.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [sheetId] - Id of the sheet
  /// [formId] - Id of the form
  static Future<void> deleteAllRecordsOfForm(Database db, String sheetId, String formId) async {
    String tableName = 'Sheet_$sheetId';
    await db.delete(tableName, where: '_id = ?', whereArgs: [formId]);
  }

  /// BOC: Get records of sheet of form id
  /// PURPOSE: To get the records of the sheet of the form id.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [sheetId] - Id of the sheet
  /// [formId] - Id of the form
  /// RETURN: List of records of the sheet of the form id
  static Future<List<String>> getRecordsOfSheetOfFormId(Database db, String sheetId, String formId) async {
    String tableName = 'Sheet_$sheetId';
    List<Map<String, dynamic>> records = await db.rawQuery('SELECT * FROM $tableName WHERE _id = ?', [formId]);
    if (records.isNotEmpty) {
      List<String> valuesOfRow = [];
      records.first.forEach((key, value) {
        valuesOfRow.add(value.toString());
      });
      return valuesOfRow;
    }
    return [];
  }

  /// BOC: Delete sheet table
  /// PURPOSE: To delete the sheet table.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [sheetId] - Id of the sheet
  static Future<void> deleteSheetTable(Database db, String sheetId) async {
    String tableName = 'Sheet_$sheetId';
    await db.execute('DROP TABLE IF EXISTS $tableName');
  }

  /// BOC: Copy data from old table to new table
  /// PURPOSE: To copy the data from the old table to the new table.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [db] - Database instance
  /// [sheetName] - Name of the sheet
  /// [newTableColumnNames] - List of new table column names
  /// [allRecordsOfPreviousTable] - List of all records of the previous table
  static Future<void> copyDataFromOldTableToNewTable(
      Database db, String sheetName, List<String> newTableColumnNames, List<List<String>> allRecordsOfPreviousTable) async {
    db.transaction((txn) async {
      for (List<String> record in allRecordsOfPreviousTable) {
        String query = insertQueryForSingleRow(sheetName, record, newTableColumnNames);
        await txn.rawInsert(query);
      }
    });
  }

  /// BOC: Insert query for single row
  /// PURPOSE: To create the insert query for the single row.
  /// BY: Anurag Chauhan ON 17-04-2024
  /// TASK ID: 148845
  /// [sheetName] - Name of the sheet
  /// [record] - List of record
  /// [newTableColumnNames] - List of new table column names
  /// RETURN: Insert query for single row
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
          query = query + newTableColumnNames[i] + ")";
          //for values
          String value = "";
          value = rowValue;
          queryValues = queryValues + "" + value + ");";
        } else {
          query = query + newTableColumnNames[i] + ",";
          //for values
          String value = "";
          value = rowValue;
          queryValues = queryValues + "" + value + ",";
        }
      }
      i++;
      k++;
    }
    return query + queryValues;
  }
}
/// EOC

class FieldIds {
  final String sheetId;
  final int columnId;
  final String fieldValue;

  FieldIds(this.sheetId, this.columnId, this.fieldValue);
}
