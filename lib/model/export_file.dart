class ExportFile {
  final String id;
  final String fileName;
  final String filePath;
  final DateTime exportDate;
  final String fileType;
  final int fileSize;

  ExportFile({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.exportDate,
    required this.fileType,
    required this.fileSize,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fileName': fileName,
      'filePath': filePath,
      'exportDate': exportDate.toIso8601String(),
      'fileType': fileType,
      'fileSize': fileSize,
    };
  }

  factory ExportFile.fromMap(Map<String, dynamic> map) {
    return ExportFile(
      id: map['id'],
      fileName: map['fileName'],
      filePath: map['filePath'],
      exportDate: DateTime.parse(map['exportDate']),
      fileType: map['fileType'],
      fileSize: map['fileSize'],
    );
  }
}
