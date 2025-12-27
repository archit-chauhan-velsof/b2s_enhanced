/// BOC: Sheets
/// PURPOSE: To display the Sheets details on the Sheets Listing Page (Standard)
/// BY: Anurag Chauhan ON 19-04-2024
/// TASK ID: 148845
class Sheets {
  late int id;
  late String sheetName;
  late String createdDate;
  late String modifiedDate;
  late String googleSheetId;

  Sheets({
    required this.id,
    required this.sheetName,
    required this.createdDate,
    required this.modifiedDate,
    required this.googleSheetId,
  });

  int get getId => id;

  set setId(int id) {
    this.id = id;
  }

  String get getSheetName => sheetName;

  set setSheetName(String sheetName) {
    this.sheetName = sheetName;
  }

  String get getCreatedDate => createdDate;

  set setCreatedDate(String createdDate) {
    this.createdDate = createdDate;
  }

  String get getModifiedDate => modifiedDate;

  set setModifiedDate(String modifiedDate) {
    this.modifiedDate = modifiedDate;
  }

  String get getGoogleSheetId => googleSheetId;

  set setGoogleSheetId(String googleSheetId) {
    this.googleSheetId = googleSheetId;
  }

  factory Sheets.fromMap(Map<String, dynamic> map) {
    return Sheets(
      id: map['_id']?? 0,
      sheetName: map['sheet_name']?? '',
      createdDate: map['created_date']?? '',
      modifiedDate: map['modified_date']?? '',
      googleSheetId: map['google_sheet_id']?? '',
    );
  }
}

/// EOC