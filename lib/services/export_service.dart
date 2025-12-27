import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../model/export_file.dart';

class ExportService {
  static final ExportService _instance = ExportService._internal();

  factory ExportService() {
    return _instance;
  }

  ExportService._internal();

  Future<Directory> get _exportDirectory async {
    final appDir = await getApplicationDocumentsDirectory();
    final exportDir = Directory(path.join(appDir.path, 'exports'));
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    return exportDir;
  }

  Future<Directory?> get _externalDirectory async {
    return await getExternalStorageDirectory();
  }

  Future<List<ExportFile>> getAllExportedFiles() async {
    final List<ExportFile> files = [];

    // Get files from app's export directory
    final exportDir = await _exportDirectory;
    await _getFilesFromDirectory(exportDir, files);

    // Get files from external storage directory
    final externalDir = await _externalDirectory;
    if (externalDir != null) {
      await _getFilesFromDirectory(externalDir, files);
    }

    return files..sort((a, b) => b.exportDate.compareTo(a.exportDate));
  }

  Future<void> _getFilesFromDirectory(
      Directory directory, List<ExportFile> files) async {
    await for (final entity in directory.list()) {
      if (entity is File) {
        final fileExt = path.extension(entity.path).toLowerCase();
        if (fileExt == '.xlsx' || fileExt == '.csv' || fileExt == '.xml') {
          final stat = await entity.stat();
          files.add(
            ExportFile(
              id: path.basename(entity.path),
              fileName: path.basename(entity.path),
              filePath: entity.path,
              exportDate: stat.modified,
              fileType: fileExt,
              fileSize: stat.size,
            ),
          );
        }
      }
    }
  }

  Future<ExportFile> saveExportedFile(String sourceFilePath) async {
    final sourceFile = File(sourceFilePath);
    if (!await sourceFile.exists()) {
      throw Exception('Source file does not exist');
    }

    final dir = await _exportDirectory;
    final fileName = path.basename(sourceFilePath);
    final targetPath = path.join(dir.path, fileName);

    await sourceFile.copy(targetPath);

    final stat = await File(targetPath).stat();
    return ExportFile(
      id: fileName,
      fileName: fileName,
      filePath: targetPath,
      exportDate: stat.modified,
      fileType: path.extension(fileName),
      fileSize: stat.size,
    );
  }

  Future<void> deleteExportedFile(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<String> getExportDirectoryPath() async {
    final dir = await _exportDirectory;
    return dir.path;
  }
}
