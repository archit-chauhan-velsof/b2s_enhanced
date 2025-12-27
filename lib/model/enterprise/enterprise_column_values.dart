/// BOC: Enterprise Column Values
/// PURPOSE: To create table for Enterprise Column Values.
/// BY: Anurag Chauhan ON 18-04-2024
/// TASK ID: 148845

class ColumnValues {
  String columnId;
  String columnName;
  bool isDefault;
  String createdDate;
  String modifiedDate;

  ColumnValues({
    required this.columnId,
    required this.columnName,
    required this.isDefault,
    required this.createdDate,
    required this.modifiedDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'column_id': columnId,
      'column_name': columnName,
      'is_default': isDefault,
      'created_date': createdDate,
      'modified_date': modifiedDate,
    };
  }

  factory ColumnValues.fromMap(Map<dynamic, dynamic> map) {
    return ColumnValues(
      columnId: map['column_id'] ?? "",
      columnName: map['column_name'] ?? "",
      isDefault: map['is_default'] ?? "",
      createdDate: map['created_date'] ?? "",
      modifiedDate: map['modified_date'] ?? "",
    );
  }
}
