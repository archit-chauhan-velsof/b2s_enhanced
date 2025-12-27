import 'package:firebase_database/firebase_database.dart';

import 'enterprise_column_values.dart';


/// BOC: Enterprise Sheet Columns
/// PURPOSE: To create table for Enterprise Sheet Columns.
/// BY: Anurag Chauhan ON 18-04-2024
/// TASK ID: 148845
/// This class will be used to create the Enterprise Sheet Columns object and perform operations on it.
/// BY: Anurag Chauhan ON 18-04-2024
class EnterpriseSheetColumns {
  List<ColumnValues>? columnValues;
  String id;
  String sheetId;
  String columnName;
  String columnType;
  bool isScannable;
  bool isUnique;
  String createdDate;
  String modifiedDate;
  bool isUniqueValidated;

  EnterpriseSheetColumns({
    required this.columnValues,
    required this.id,
    required this.sheetId,
    required this.columnName,
    required this.columnType,
    required this.isScannable,
    required this.isUnique,
    required this.createdDate,
    required this.modifiedDate,
    required this.isUniqueValidated,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sheet_id': sheetId,
      'column_name': columnName,
      'column_type': columnType,
      'is_scannable': isScannable,
      'is_unique': isUnique,
      'created_date': createdDate,
      'modified_date': modifiedDate,
      'column_values': columnValues == null ? null : columnValues?.map((x) => x.toMap()).toList(),
    };
  }

  factory EnterpriseSheetColumns.fromMap(Map<String, dynamic> map) {
    return EnterpriseSheetColumns(
      columnValues: map['column_values'] == null ? null : List<ColumnValues>.from(map['column_values'].map((x) => ColumnValues.fromMap(x))),
      id: map['id'] ?? "",
      sheetId: map['sheet_id'] ?? "",
      columnName: map['column_name'] ?? "",
      columnType: map['column_type'] ?? "",
      isScannable: map['is_scannable'] ?? false,
      isUnique: map['is_unique'] ?? false,
      createdDate: map['created_date'] ?? "",
      modifiedDate: map['modified_date'] ?? "",
      isUniqueValidated: map['isUniqueValidated'] ?? false,
    );
  }

  static List<EnterpriseSheetColumns> fromSnapshot(DataSnapshot snapshot) {
    var data = snapshot.value as Map<dynamic, dynamic>;
    final sortedKeys = data.keys.toList()..sort();
    List<EnterpriseSheetColumns> columns = [];
    for (var key in sortedKeys) {
      var sheetColumns = Map<String, dynamic>.from(data[key]);
      columns.add(EnterpriseSheetColumns.fromMap(sheetColumns));
    }
    return columns;
  }
}