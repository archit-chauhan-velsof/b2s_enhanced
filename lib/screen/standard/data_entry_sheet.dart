import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/common/constants.dart';
import 'package:barcodetosheet/database/database_helper.dart';
import 'package:barcodetosheet/database/dynamic_tables.dart';
import 'package:barcodetosheet/database/table_sheet_columns.dart';
import 'package:barcodetosheet/model/standard/sheet_columns.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:sqflite/sqflite.dart';

/// BOC: Data Entry Sheet
/// PURPOSE: To create a Data Entry Sheet for the user to enter data.
/// BY: Anurag Chauhan on 22-04-2024
/// TASK ID: 148845

class DataEntrySheet extends StatefulWidget {
  final int sheetId;
  final String sheetName;
  final bool isPreview;

  const DataEntrySheet({
    Key? key,
    required this.sheetId,
    required this.sheetName,
    required this.isPreview,
  }) : super(key: key);

  @override
  _DataEntrySheetState createState() => _DataEntrySheetState();
}

class _DataEntrySheetState extends State<DataEntrySheet> {
  late List<TextEditingController> _columnControllers;
  late List<FocusNode> _focusNodes;
  late List<SheetColumns> fetchedColumns;
  late Database db;
  late List<List<String>> dataEntries;
  final DatabaseHelper databaseHelper = DatabaseHelper();
  bool _isEditingRow = false;
  final _formKey = GlobalKey<FormState>();
  String formId = "";
  bool _isPreview = false;
  int row = -1;
  int selectedField = -1;

  @override
  void initState() {
    super.initState();
    _columnControllers = [];
    _focusNodes = [];
    fetchedColumns = [];
    dataEntries = [];
    _isPreview = widget.isPreview;
    // BOC: Fix for duplicate getColumns() call
    // PURPOSE: getColumns() was called twice, causing unnecessary database queries
    // BY: Claude Code on 29-12-2025
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
      await getColumns();
    });
    // EOC: Fix for duplicate getColumns() call
  }

  Future<void> getColumns() async {
    try {
      db = (await databaseHelper.database)!;
      fetchedColumns = await TableSheetColumns.fetchAllSheetColumnsOfSheet(
        db,
        widget.sheetId.toString(),
      );
      _columnControllers = List.generate(
        fetchedColumns.length,
        (index) => TextEditingController(),
      );
      _focusNodes = List.generate(
        fetchedColumns.length,
        (index) => FocusNode(),
      );
      final data = await DynamicTables.getAllRecordsOfSheet(db, widget.sheetId.toString());
      setState(() {
        dataEntries = data;
        print('Data Entries: $dataEntries');
      });
    } catch (e, stackTrace) {
      print('Error fetching columns: $e');
      Sentry.captureException(e, stackTrace: stackTrace);
    }
  }

  void togglePreview() {
    setState(() {
      _isPreview = !_isPreview;
    });
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () {
        if (_isEditingRow) {
          setState(() {
            _isEditingRow = false;
            row = -1;
            formId = '';
            _columnControllers.forEach((element) {
              element.clear();
            });
          });
        } else {
          Navigator.pop(context);
        }
        return Future.value(false);
      },
      child: Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_isPreview ? 'Preview Sheet' : 'Enter Data to Sheet'),
                Text(
                  widget.sheetName,
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
            actions: [
              if (widget.sheetName.isNotEmpty)
                IconButton(
                  icon: _isPreview ? Icon(Icons.edit) : Icon(Icons.preview_sharp),
                  onPressed: togglePreview,
                ),
              PopupMenuButton(
                itemBuilder: (BuildContext context) => <PopupMenuEntry>[
                  PopupMenuItem(
                    child: Text('Export EXCEL'),
                    value: 'Export EXCEL',
                    onTap: () async {
                      try {
                        await exportFile(db, context, widget.sheetName, widget.sheetId.toString(), true, kAppType1, 'xlsx');
                      } catch (e, stackTrace) {
                        print('Error exporting XLSX file: $e');
                        print('Stack Trace: $stackTrace');
                        Sentry.captureException(e, stackTrace: stackTrace);
                      }
                    },
                  ),
                  PopupMenuItem(
                    child: Text('Export CSV'),
                    value: 'Export CSV',
                    onTap: () async {
                      try {
                        await exportFile(db, context, widget.sheetName, widget.sheetId.toString(), true, kAppType1, 'csv');
                      } catch (e, stackTrace) {
                        print('Error exporting CSV file: $e');
                        Sentry.captureException(e, stackTrace: stackTrace);
                      }
                    },
                  ),
                  PopupMenuItem(
                    child: Text('Export XML'),
                    value: 'Export XML',
                    onTap: () async {
                      try {
                        await exportFile(db, context, widget.sheetName, widget.sheetId.toString(), true, kAppType1, 'xml');
                      } catch (e, stackTrace) {
                        print('Error exporting XML file: $e');
                        Sentry.captureException(e, stackTrace: stackTrace);
                      }
                    },
                  ),
                  PopupMenuItem(
                    child: Text('Email EXCEL'),
                    value: 'Email EXCEL',
                    onTap: () async {
                      try {
                        final filePath = await createDataToExportXLSX(widget.sheetId.toString(), widget.sheetName, db, kAppType1);
                        await sendEmailWithAttachment("Regarding EXCEL", "Hi there, please find the attachment", filePath);
                      } catch (e, stackTrace) {
                        print('Error exporting XML file: $e');
                        Sentry.captureException(e, stackTrace: stackTrace);
                      }
                    },
                  ),
                  PopupMenuItem(
                    child: Text('Email CSV'),
                    value: 'Email CSV',
                    onTap: () async {
                      try {
                        final filePath = await createDataToExportCSV(widget.sheetId.toString(), widget.sheetName, db, kAppType1);
                        await sendEmailWithAttachment("Regarding CSV", "Hi there, please find the attachment", filePath);
                      } catch (e, stackTrace) {
                        print('Error exporting XML file: $e');
                        Sentry.captureException(e, stackTrace: stackTrace);
                      }
                    },
                  ),
                  PopupMenuItem(
                    child : Text('Email XML'),
                    value: 'Email XML',
                    onTap: () async {
                      try {
                        final filePath = await createDataToExportXML(widget.sheetId.toString(), widget.sheetName, db, kAppType1);
                        await sendEmailWithAttachment("Regarding XML", "Hi there, please find the attachment", filePath);
                      } catch (e, stackTrace) {
                        print('Error exporting XML file: $e');
                        Sentry.captureException(e, stackTrace: stackTrace);
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
          body: fetchedColumns.isNotEmpty
              ? Column(
                  children: [
                    if (!_isPreview)
                      Expanded(
                        flex: 4,
                        child: Container(
                          color: Colors.grey[200],
                          child: SingleChildScrollView(
                            child: Form(
                              key: _formKey,
                              child: Column(
                                children: List.generate(
                                  fetchedColumns.length,
                                  (index) => Container(
                                    color: _isEditingRow ? Colors.grey : Colors.grey[200],
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 1,
                                          child: Text(
                                            '${fetchedColumns[index].columnName}:',
                                            style: TextStyle(fontWeight: FontWeight.bold),
                                            textAlign: TextAlign.end,
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Padding(
                                            padding: const EdgeInsets.all(8.0),
                                            child: TextFormField(
                                              controller: _columnControllers[index],
                                              focusNode: _focusNodes[index],
                                              onTap: () {
                                                setState(() {
                                                  selectedField = index;
                                                });
                                              },
                                              onEditingComplete: (){
                                                FocusScope.of(context).nextFocus();
                                              },
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      flex: 4,
                      child: ListView(
                        scrollDirection: Axis.vertical,
                        children: <Widget>[
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columns: [
                                DataColumn(label: Text('S. No.')),
                                ...fetchedColumns.map(
                                  (column) => DataColumn(
                                    label: Text(column.columnName),
                                  ),
                                ),
                              ],
                              rows: [
                                if (dataEntries.isNotEmpty)
                                  for (int row = 0; row < dataEntries.length; row++)
                                    DataRow(
                                      onLongPress: () {
                                        if (!_isPreview) {
                                          _editOrDeleteData(dataEntries[row].first, row + 1);
                                        }
                                      },
                                      cells: [
                                        for (int i = 0; i < dataEntries[row].length; i++)
                                          DataCell(
                                            i == 0
                                                ? Text('${row + 1}')
                                                : Container(
                                                    color: _isEditingRow && row + 1 == this.row ? Colors.grey : null,
                                                    child: Text(dataEntries[row][i]),
                                                  ),
                                          ),
                                      ],
                                    ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_isPreview) Expanded(flex: 1, child: Container()),
                  ],
                )
              : Center(
                  child: CircularProgressIndicator(),
                ),
          floatingActionButton: _isPreview
              ? null
              : Padding(
                  padding: EdgeInsets.only(left: 32.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      FloatingActionButton(
                        onPressed: () {},
                        tooltip: 'Reset',
                        child: Icon(Icons.edit),
                        heroTag: 'reset_data',
                      ),
                      FloatingActionButton(
                        onPressed: () async {
                            if(selectedField == -1) return;
                            _columnControllers[selectedField].text = await scanBarcode(context);
                            selectedField = -1;
                        },
                        tooltip: 'scanner',
                        child: Icon(Icons.barcode_reader),
                        heroTag: 'Scan Barcode',
                      ),
                      FloatingActionButton(
                        onPressed: _onAddData,
                        tooltip: 'Save',
                        child: Icon(Icons.save),
                        heroTag: 'save_data',
                      ),
                    ],
                  ),
                )),
    );
  }

  void _editOrDeleteData(String formId, int row) async {
    final result = await showDataAlertDialog(context, widget.sheetName, row);
    if (result == 'edit') {
      setState(() {
        _isEditingRow = true;
        this.formId = formId;
        this.row = row;
        for (int i = 0; i < fetchedColumns.length; i++) {
          _columnControllers[i].text = dataEntries[row - 1][i + 1];
        }
      });
    } else if (result == 'delete') {
      try {
        await DynamicTables.deleteAllRecordsOfForm(db, widget.sheetId.toString(), formId);
      } catch (e, stackTrace) {
        print('Error deleting data: $e');
        Sentry.captureException(e, stackTrace: stackTrace);
      }
      final data = await DynamicTables.getAllRecordsOfSheet(db, widget.sheetId.toString());
      setState(() {
        dataEntries = data;
      });
    }
  }

  _onAddData() async {
    if (_formKey.currentState!.validate()) {
      String createdDateTime = getCurrentDateTime();
      List<FieldIds> fieldIdsArrayList = [];
      for (int i = 0; i < fetchedColumns.length; i++) {
        fieldIdsArrayList.add(FieldIds(widget.sheetId.toString(), int.parse(fetchedColumns[i].id), _columnControllers[i].text.trim()));
        print('Field Ids Value : ${fieldIdsArrayList[i].sheetId} ${fieldIdsArrayList[i].columnId} ${fieldIdsArrayList[i].fieldValue}');
      }
      if (_isEditingRow) {
        await DynamicTables.updateAllFormDataToDatabase(db, fieldIdsArrayList, getCurrentDateTime(), formId);
        setState(() {
          List<String> updatedRow = [row.toString()];
          updatedRow.addAll(_columnControllers.map((e) => e.text).toList());
          dataEntries[row - 1] = updatedRow;
          _isEditingRow = false;
          row = -1;
          formId = '';
          _columnControllers.forEach((element) {
            element.clear();
          });
          _focusNodes[0].requestFocus();
        });
      } else {
        await DynamicTables.insertAllFormDataToDatabase(db, fieldIdsArrayList, createdDateTime);
        int lastInsertedId = await DynamicTables.getLastInsertedFormId(db, widget.sheetId.toString());
        dataEntries.add(_columnControllers.map((e) => e.text).toList());
        dataEntries.last.insert(0, lastInsertedId.toString());
        _columnControllers.forEach((element) {
          element.clear();
        });
        _focusNodes[0].requestFocus();
        setState(() {});
      }
    }
  }

  // BOC: Fix for missing FocusNode disposal
  // PURPOSE: FocusNodes must be disposed to prevent memory leaks
  // BY: Claude Code on 29-12-2025
  @override
  void dispose() {
    // Dispose all text controllers
    for (TextEditingController controller in _columnControllers) {
      controller.dispose();
    }
    // Dispose all focus nodes
    for (FocusNode focusNode in _focusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }
  // EOC: Fix for missing FocusNode disposal
}
