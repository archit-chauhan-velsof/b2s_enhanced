import 'package:flutter/foundation.dart';
import '../model/export_file.dart';
import '../services/export_service.dart';

class ExportProvider extends ChangeNotifier {
  final ExportService _exportService = ExportService();
  List<ExportFile> _exportedFiles = [];
  bool _isLoading = false;
  bool _isInitialized = false;

  List<ExportFile> get exportedFiles => _exportedFiles;
  bool get isLoading => _isLoading;

  Future<void> loadExportedFiles() async {
    if (_isLoading) return;

    _isLoading = true;
    notifyListeners();

    try {
      _exportedFiles = await _exportService.getAllExportedFiles();
      _isInitialized = true;
    } catch (e) {
      debugPrint('Error loading exported files: $e');
      _exportedFiles = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<ExportFile?> saveExportedFile(String sourceFilePath) async {
    try {
      final exportedFile =
          await _exportService.saveExportedFile(sourceFilePath);

      // Only reload all files if we haven't initialized yet
      if (!_isInitialized) {
        await loadExportedFiles();
      } else {
        // Otherwise, just add the new file to our list
        _exportedFiles = [exportedFile, ..._exportedFiles];
        notifyListeners();
      }

      return exportedFile;
    } catch (e) {
      debugPrint('Error saving exported file: $e');
      return null;
    }
  }

  Future<void> deleteExportedFile(ExportFile file) async {
    try {
      await _exportService.deleteExportedFile(file.filePath);
      _exportedFiles.removeWhere((f) => f.id == file.id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting exported file: $e');
    }
  }

  Future<String> getExportDirectoryPath() async {
    return await _exportService.getExportDirectoryPath();
  }

  // Call this when the app starts or when we need to refresh the file list
  Future<void> initialize() async {
    if (!_isInitialized) {
      await loadExportedFiles();
    }
  }
}
