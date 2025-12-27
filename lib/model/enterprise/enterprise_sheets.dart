import 'package:firebase_database/firebase_database.dart';

/// BOC: Enterprise Sheets
/// PURPOSE: To create table for Enterprise Sheets.
/// BY: Anurag Chauhan ON 18-04-2024
/// TASK ID: 148845
/// This class will be used to create the Enterprise Sheets object and perform operations on it.
class EnterpriseSheets {
  String? id;
  String? createdDate;
  String? enterpriseName;
  bool isLocked = false;
  String? lockedById;
  String? lockedByUser;
  String? modifiedDate;
  String? ownerId;
  String? ownerName;
  String? sheetName;

  EnterpriseSheets({
    this.id,
    this.createdDate,
    this.enterpriseName,
    this.isLocked = false,
    this.lockedById,
    this.lockedByUser,
    this.modifiedDate,
    this.ownerId,
    this.ownerName,
    this.sheetName,
  });

  // Convert a EnterpriseSheets object into a Map object
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'created_date': createdDate,
      'enterprise_name': enterpriseName,
      'is_locked': isLocked,
      'locked_by_id': lockedById,
      'locked_by_user': lockedByUser,
      'modified_date': modifiedDate,
      'owner_id': ownerId,
      'owner_name': ownerName,
      'sheet_name': sheetName,
    };
  }

  // Create a EnterpriseSheets object from a Map object
  EnterpriseSheets.fromMap(Map<String, dynamic> map) {
    id = map['id'] ?? "";
    createdDate = map['created_date'] ?? "";
    enterpriseName = map['enterprise_name'] ?? "";
    isLocked = map['is_locked'] ?? false;
    lockedById = map['locked_by_id'] ?? "";
    lockedByUser = map['locked_by_user'] ?? "";
    modifiedDate = map['modified_date'] ?? "";
    ownerId = map['owner_id'] ?? "";
    ownerName = map['owner_name'] ?? "";
    sheetName = map['sheet_name'] ?? "";
  }

  // Static method to create a list of EnterpriseSheets from a snapshot
  static List<EnterpriseSheets> fromSnapshot(DataSnapshot snapshot) {
    var data = snapshot.value as Map<dynamic, dynamic>;
    return data.entries.map((entry) {
      var sheetData = Map<String, dynamic>.from(entry.value);
      return EnterpriseSheets.fromMap(sheetData);
    }).toList();
  }
}
