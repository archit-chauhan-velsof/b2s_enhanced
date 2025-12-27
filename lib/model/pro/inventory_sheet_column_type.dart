class InventorySheetColumnType {
  String id;
  String columnId;
  String columnValue;
  String isDefault;
  String updateFlag;
  String createdDate;
  String modifiedDate;

  InventorySheetColumnType({
    required this.id,
    required this.columnId,
    required this.columnValue,
    required this.isDefault,
    required this.updateFlag,
    required this.createdDate,
    required this.modifiedDate,
  });

  factory InventorySheetColumnType.fromJson(Map<String, dynamic> json) {
    return InventorySheetColumnType(
      id: json['id'] ?? '',
      columnId: json['column_id'] ?? '',
      columnValue: json['column_value'] ?? '',
      isDefault: json['isDefault'] ?? '',
      updateFlag: json['update_flag'] ?? '',
      createdDate: json['created_date'] ?? '',
      modifiedDate: json['modified_date'] ?? '',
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
