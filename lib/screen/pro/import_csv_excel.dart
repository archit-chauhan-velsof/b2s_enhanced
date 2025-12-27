import 'package:barcodetosheet/common/background_tasks.dart';
import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/common/constants.dart';
import 'package:barcodetosheet/database/database_helper.dart';
import 'package:barcodetosheet/database/table_inventory_sheets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:sqflite/sqflite.dart';

/// BOC: Import Excel/CSV File
/// PURPOSE: This screen will import the Excel/CSV file into the database.
/// BY: Anurag Chauhan ON 10-05-2024
/// TASK ID: 148845
class ImportExcelCSVFile extends StatefulWidget {
  static const route = 'import_excel_csv_file';
  final String module;

  ImportExcelCSVFile({super.key, this.module = ""});

  @override
  State<ImportExcelCSVFile> createState() => _ImportExcelCSVFileState();
}

class _ImportExcelCSVFileState extends State<ImportExcelCSVFile> {
  late Database db;
  bool _isImporting = false;
  double _importProgress = 0;
  String _importStatus = '';

  initDatabase() async {
    db = (await DatabaseHelper().database)!;
  }

  @override
  void initState() {
    super.initState();
    initDatabase();
  }

  void _updateImportProgress(Map<String, dynamic> progress) {
    if (!mounted) return;
    
    setState(() {
      _importProgress = progress[ImportData.PROGRESS_KEY].toDouble();
      _importStatus = progress[ImportData.STATUS_KEY];
      
      if (_importProgress == 100 || _importProgress == -1) {
        _isImporting = false;
      }
    });
  }

  Future<void> _startImport(String sheetName, int noOfColumns) async {
    setState(() {
      _isImporting = true;
      _importProgress = 0;
      _importStatus = 'Starting import...';
    });

    try {
      final message = await importExcelOrCSVFile(
        db,
        sheetName,
        noOfColumns,
        widget.module,
        onProgress: _updateImportProgress,
      );

      if (mounted) {
        showSnackBar(context, message);
        if (message.contains('successfully')) {
          Navigator.pop(context);
        }
        else{
          setState(() {
            _isImporting = false;
            _importStatus = message;
          }
          );
        }
      }

    } catch (e, stackTrace) {
      print('Error during import: $e');
      Sentry.captureException(e, stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _isImporting = false;
        });
        showSnackBar(context, 'Error during import: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isImporting,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Import Excel/CSV File'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_isImporting) ...[
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const Text(
                          'Importing Data',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        LinearProgressIndicator(
                          value: _importProgress / 100,
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _importProgress == -1 ? Colors.red : Colors.blue,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${_importProgress.round()}%',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _importStatus,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _importProgress == -1 ? Colors.red : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
              ElevatedButton.icon(
                onPressed: _isImporting ? null : () => _showImportDialog(context),
                icon: Icon(_isImporting ? Icons.hourglass_empty : Icons.upload_file),
                label: Text(_isImporting ? 'Importing...' : 'Import Excel/CSV File'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Future<void> _showImportDialog(BuildContext context) async {
    final _formKey = GlobalKey<FormState>();
    String sheetName = '';
    String noOfColumns = '';

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
            title: const Text('Import Excel/CSV File'),
            content: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    enabled: !_isImporting,
                    decoration: const InputDecoration(
                      hintText: 'Enter Sheet Name',
                    ),
                    onChanged: (value) {
                      sheetName = value;
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter sheet name';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    enabled: !_isImporting,
                    decoration: const InputDecoration(
                      hintText: 'Enter No of Columns',
                    ),
                    onChanged: (value) {
                      noOfColumns = value;
                    },
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter no of columns';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: _isImporting ? null : () {
                  Navigator.pop(context);
                },
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: _isImporting ? null : () async {
                  if (!_formKey.currentState!.validate()) {
                    return;
                  }

                  if (await TableInventorySheets.checkSheetExistWithSameName(db, sheetName) && widget.module == kAppType2) {
                    showSnackBar(context, 'Sheet with this name already exists');
                    return;
                  }

                  Navigator.pop(context);
                  await _startImport(sheetName, int.parse(noOfColumns));
                },
                child: const Text('Import'),
              ),
            ],
        );
      },
    );
  }
}
