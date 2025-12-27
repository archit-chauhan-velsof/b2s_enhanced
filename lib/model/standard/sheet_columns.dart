/// BOC: Sheet Columns Model Class
/// PURPOSE: To store the columns of a sheet.
/// BY: Anurag Chauhan ON 19-04-2024
/// PM ID: ----

class SheetColumns {
  String id;
  String sheetId;
  String columnName;
  String createdDate;
  String modifiedDate;

  SheetColumns({
    required this.id,
    required this.sheetId,
    required this.columnName,
    required this.createdDate,
    required this.modifiedDate,
  });

  // Factory constructor to create SheetColumns object from map
  factory SheetColumns.fromMap(Map<String, dynamic> map) {
    return SheetColumns(
      id: map['id'] ?? "",
      sheetId: map['sheet_id'] ?? "",
      columnName: map['column_name'] ?? "",
      createdDate: map['created_date'] ?? "",
      modifiedDate: map['modified_date'] ?? "",
    );
  }

  // Convert SheetColumns object to map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sheet_id': sheetId,
      'column_name': columnName,
      'created_date': createdDate,
      'modified_date': modifiedDate,
    };
  }
}
/// EOC: Sheet Columns Model Class