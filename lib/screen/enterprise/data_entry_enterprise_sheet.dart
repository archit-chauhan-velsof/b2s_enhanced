import 'dart:collection';

import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/common/constants.dart';
import 'package:barcodetosheet/model/enterprise/enterprise_columns.dart';
import 'package:barcodetosheet/model/enterprise/field_id.dart';
import 'package:barcodetosheet/screen/common/custom_app_bar.dart';
import 'package:barcodetosheet/screen/common/custom_form.dart';
import 'package:barcodetosheet/screen/enterprise/table_data_source.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

import '../../helper/local_shared_preferences.dart';

/// BOC: Data Entry Sheet for Enterprise
/// PURPOSE: To create a Data Entry Sheet for the user to enter data.
/// BY: Anurag Chauhan on 22-05-2024
/// TASK ID: 148845
class EnterpriseDataEntrySheet extends StatefulWidget {
  final String sheetId;
  final String sheetName;
  final bool isPreview;

  const EnterpriseDataEntrySheet({
    Key? key,
    required this.sheetId,
    required this.sheetName,
    required this.isPreview,
  }) : super(key: key);

  @override
  _EnterpriseDataEntrySheetState createState() => _EnterpriseDataEntrySheetState();
}

class _EnterpriseDataEntrySheetState extends State<EnterpriseDataEntrySheet> {
  late List<TextEditingController> _columnControllers;
  late List<FocusNode> _columnFocusNodes;
  late List<EnterpriseSheetColumns> fetchedColumns;
  List<List<String>> columnValues = [];
  List<String> updatedBy = [];
  List<String> updatedAt = [];

  late DatabaseReference dbSheetValues;
  late DatabaseReference dbColumns;
  late List<List<String>> dataEntries;
  bool _isEditingRow = false;
  final _formKey = GlobalKey<FormState>();
  String formId = "";
  bool _isPreview = false;
  int row = -1;
  int selectedField = -1;
  bool _isLoading = false;
  List<String> formIds = [];
  final dataGridController = DataGridController();
  List<RowColumnIndex> selectedRows = [];
  int selectedRow = -1;
  bool _isFiltersApplied = false;
  Map<String, double> columnWidths = {};
  int selectedTableRow = -1;

  @override
  void initState() {
    super.initState();
    _columnControllers = [];
    _columnFocusNodes = [];
    fetchedColumns = [];
    dataEntries = [];
    _isPreview = widget.isPreview;
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      getData();
    });
  }

  /// BOC: getData Method for fetching data from Firebase Database.
  /// PURPOSE: To fetch data from Firebase Database.
  /// BY: Anurag Chauhan on 22-05-2024
  /// TASK ID: 148845
  Future<void> getData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      dbSheetValues =
          FirebaseDatabase.instance.ref().child('sheet_values').child(await LocalSharedPreference().getFirebaseEnterpriseId()).child(widget.sheetId);
      dbColumns =
          FirebaseDatabase.instance.ref().child('sheet_columns').child(await LocalSharedPreference().getFirebaseEnterpriseId()).child(widget.sheetId);

      fetchedColumns = EnterpriseSheetColumns.fromSnapshot(await dbColumns.get());
      columnWidths = fetchedColumns.asMap().map((key, value) => MapEntry(key.toString(), double.nan));
      columnWidths['Updated By'] = double.nan;
      columnWidths['S. No.'] = double.nan;

      _columnControllers = List.generate(
        fetchedColumns.length,
        (index) => TextEditingController(),
      );

      _columnFocusNodes = List.generate(
        fetchedColumns.length,
        (index) => FocusNode(),
      );

      for (int i = 0; i < fetchedColumns.length; i++) {
        columnValues.add([]);
      }

      for (int i = 0; i < fetchedColumns.length; i++) {
        if (fetchedColumns[i].columnType == kInventoryColumnTypes[4] || fetchedColumns[i].columnType == kInventoryColumnTypes[5]) {
          columnValues[i] = fetchedColumns[i].columnValues!.map((e) => e.columnName).toList();
          _columnControllers[i].text = columnValues[i].isNotEmpty ? columnValues[i].first : '';
        } else {
          columnValues[i] = [];
        }
      }

      final preData = (await dbSheetValues.get()).value;
      final data = preData == null ? {} : preData as Map<dynamic, dynamic>;
      final listOfFetchedColumnIDs = fetchedColumns.map((e) => e.id).toList();

      data.entries.map((entry) {
        formIds.add(entry.key.toString());
      });
      dbSheetValues.onChildAdded.listen((event) {
        if (!mounted) return;
        var data = event.snapshot.value as Map<dynamic, dynamic>;
        updatedBy.add(data['updated_by_user'] ?? "");
        updatedAt.add(data['modified_date'] ?? "");
        var entry = listOfFetchedColumnIDs.map((id) {
          return data.containsKey(id) ? data[id].toString() : '';
        }).toList();
        formIds.add(event.snapshot.key!);
        setState(() {
          dataEntries.add(entry);
        });
      });

      dbSheetValues.onChildChanged.listen((event) {
        if (!mounted) return;
        var data = event.snapshot.value as Map<dynamic, dynamic>;
        updatedBy[formIds.indexOf(event.snapshot.key!)] = data['updated_by_user'] ?? "";
        updatedAt[formIds.indexOf(event.snapshot.key!)] = data['modified_date'] ?? "";
        var entry = listOfFetchedColumnIDs.map((id) {
          return data.containsKey(id) ? data[id].toString() : '';
        }).toList();
        var index = formIds.indexOf(event.snapshot.key!);
        setState(() {
          dataEntries[index] = entry;
        });
      });

      dbSheetValues.onChildRemoved.listen((event) {
        if (!mounted) return;
        var index = formIds.indexOf(event.snapshot.key!);
        setState(() {
          dataEntries.removeAt(index);
          formIds.removeAt(index);
        });
      });

      setState(() {
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      print('Error fetching columns: $e');
      print('Stack Trace: $stackTrace');
      Sentry.captureException(e, stackTrace: stackTrace);
    }
  }

  void togglePreview() {
    setState(() {
      _isPreview = !_isPreview;
      selectedRows = [];
      selectedRow = -1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () {
        print('Back Pressed');
        if (_isEditingRow) {
          setState(() {
            _isEditingRow = false;
            row = -1;
            formId = '';
            for (int i = 0; i < fetchedColumns.length; i++) {
              if (fetchedColumns[i].columnType == kInventoryColumnTypes[4] || fetchedColumns[i].columnType == kInventoryColumnTypes[5])
                _columnControllers[i].text = columnValues[i].first;
              else
                _columnControllers[i].clear();
            }
          });
          return Future.value(false);
        } else {
          return Future.value(true);
        }
      },
      child: Scaffold(
        appBar: CustomAppBar(
          isPreview: _isPreview,
          sheetName: widget.sheetName,
          sheetId: widget.sheetId,
          togglePreview: togglePreview,
          kAppType: kAppType3,
        ),
        body: Column(
          children: [
            if (!_isPreview)
              CustomFormWidget(
                  formKey: _formKey,
                  fetchedColumns: fetchedColumns,
                  columnControllers: _columnControllers,
                  focusNodes: _columnFocusNodes,
                  selectedField: selectedField,
                  setSelectedField: (index) {
                    selectedField = index;
                  },
                  columnValues: columnValues,
                  validateFormField: validateFormField),
            if (_isLoading) LinearProgressIndicator(),
            if (!_isLoading && _isPreview)
              Expanded(
                flex: 1,
                child: Container(
                    child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'Search',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            selectedRows = [];
                            selectedRow = -1;
                            for (int i = 0; i < dataEntries.length; i++) {
                              for (int j = 0; j < fetchedColumns.length; j++) {
                                if (dataEntries[i][j].toLowerCase().contains(value.toLowerCase())) {
                                  selectedRows.add(RowColumnIndex(i, j));
                                }
                              }
                            }
                            setState(() {});
                          },
                        ),
                      ),
                    ),
                    Text('${selectedRow + 1}/${selectedRows.length}'),
                    IconButton(
                        onPressed: () {
                          if (selectedRow != -1 && selectedRow != 0) {
                            setState(() {
                              selectedRow--;
                            });
                            dataGridController.scrollToRow(selectedRows[selectedRow].rowIndex + 0);
                          }
                        },
                        icon: Icon(Icons.skip_previous)),
                    IconButton(
                        onPressed: () {
                          if (selectedRow != selectedRows.length - 1) {
                            setState(() {
                              selectedRow++;
                            });
                            dataGridController.scrollToRow(selectedRows[selectedRow].rowIndex + 0);
                          }
                        },
                        icon: Icon(Icons.skip_next)),
                  ],
                )),
              ),
            Expanded(
              flex: 4,
              child: _isLoading
                  ? Container()
                  : SfDataGrid(
                      controller: dataGridController,
                      gridLinesVisibility: GridLinesVisibility.both,
                      allowEditing: true,
                      allowFiltering: true,
                      selectionMode: SelectionMode.single,
                      navigationMode: GridNavigationMode.row,
                      editingGestureType: EditingGestureType.doubleTap,
                      columnWidthMode: ColumnWidthMode.auto,
                      allowColumnsResizing: true,
                      columnResizeMode: ColumnResizeMode.onResize,
                      onColumnResizeUpdate: (details) {
                        setState(() {
                          if (columnWidths.isNotEmpty) columnWidths[details.column.columnName] = details.width;
                        });
                        return true;
                      },
                      onCellTap: (details){
                        if (details.rowColumnIndex.rowIndex != 0 && !_isFiltersApplied) {
                          selectedTableRow = details.rowColumnIndex.rowIndex;
                        }
                      },
                      headerRowHeight: 50.0,
                      source: DataSource(
                          dataEntries: dataEntries, fetchedColumns: fetchedColumns, context: context, updateAt: updatedAt, updateBy: updatedBy),
                      columns: [
                        GridColumn(
                            width: columnWidths['Updated By'] ?? double.nan,
                            minimumWidth: 30.0,
                            label: Align(
                              child: Text(
                                ' Updated By',
                                textAlign: TextAlign.left,
                              ),
                              alignment: Alignment.centerLeft,
                            ),
                            visible: _isPreview,
                            columnName: 'Updated By'),
                        GridColumn(
                          minimumWidth: 30.0,
                          width: columnWidths['S. No'] ?? double.nan,
                          label: Align(
                            child: Text(
                              ' S. No.',
                              textAlign: TextAlign.left,
                            ),
                            alignment: Alignment.centerLeft,
                          ),
                          columnName: 'S. No.',
                          allowEditing: true,
                        ),
                        ...fetchedColumns.map(
                          (column) => GridColumn(
                              minimumWidth: 30,
                              width: columnWidths[column.columnName] ?? double.nan,
                              label: Align(
                                child: Text(
                                  column.columnName,
                                  textAlign: TextAlign.center,
                                ),
                                alignment: Alignment.centerLeft,
                              ),
                              columnName: column.columnName,
                              allowEditing: true),
                        ),
                      ],
                      onCellLongPress: (details) {
                        if (details.rowColumnIndex.rowIndex != 0 && !_isFiltersApplied) {
                          _editOrDeleteData(formIds[details.rowColumnIndex.rowIndex - 1], details.rowColumnIndex.rowIndex);
                        }
                      },
                      onFilterChanged: (details) {
                        if (details.filterConditions.isNotEmpty) {
                          _isFiltersApplied = true;
                        } else {
                          _isFiltersApplied = false;
                        }
                      },
                    ),
            ),
            if (!_isPreview) Expanded(flex: 1, child: Container()),
          ],
        ),
        floatingActionButton: _isPreview
            ? null
            : Padding(
                padding: EdgeInsets.only(left: 32.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    FloatingActionButton(
                      onPressed: () {
                        if(selectedTableRow != -1)
                        _editOrDeleteData(formIds[selectedTableRow - 1], selectedTableRow);
                      },
                      tooltip: 'Edit',
                      child: Icon(Icons.edit),
                      heroTag: 'edit_data',
                    ),
                    FloatingActionButton(
                      onPressed: () async {
                        if (selectedField == -1) return;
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
              ),
      ),
    );
  }

  void _editOrDeleteData(String formId, int row) async {
    final result = await showDataAlertDialog(context, widget.sheetName, row);
    if (result == 'edit') {
        if (_isPreview) {
          dataGridController.scrollToRow(row - 1);
          setState(() {
            _isPreview = false;
          });
          selectedRows = [];
          selectedRow = -1;
        }
        _isEditingRow = true;
        this.formId = formId;
        this.row = row;
        for (int i = 0; i < fetchedColumns.length; i++) {
          if (fetchedColumns[i].columnType == kInventoryColumnTypes[4] || fetchedColumns[i].columnType == kInventoryColumnTypes[5]) {
            if (columnValues[i].contains(dataEntries[row - 1][i]))
              _columnControllers[i].text = dataEntries[row - 1][i];
            else
              _columnControllers[i].text = columnValues[i].first;
          } else
            _columnControllers[i].text = dataEntries[row - 1][i];
        }
    } else if (result == 'delete') {
      try {
        await dbSheetValues.child(formId).remove();
        formIds.remove(formId);
      } catch (e, stackTrace) {
        print('Error deleting data: $e');
        Sentry.captureException(e, stackTrace: stackTrace);
      }
    }
    selectedTableRow = -1;
  }

  _onAddData() async {
    if (_formKey.currentState!.validate()) {
      List<FieldIds> fieldIdsArrayList = [];
      for (int i = 0; i < fetchedColumns.length; i++) {
        fieldIdsArrayList.add(FieldIds(widget.sheetId.toString(), fetchedColumns[i].id, _columnControllers[i].text.trim(), ''));
      }
      if (_isEditingRow) {
        HashMap<String, dynamic> data = HashMap();
        for (int i = 0; i < fetchedColumns.length; i++) {
          data[fetchedColumns[i].id] = _columnControllers[i].text.trim();
          data['is_locked'] = 'false';
          data['locked_by_user'] = '';
          data['updated_by_id'] = await LocalSharedPreference().getEmailId();
          data['modified_date'] = getCurrentDateTime();
          data['updated_by_user'] = await LocalSharedPreference().getUserName();
        }
        dbSheetValues.child(formId).set(data);
        dataGridController.scrollToRow(row - 1);
        _isEditingRow = false;
        row = -1;
        formId = '';
        _columnControllers.forEach((element) {
          int index = _columnControllers.indexOf(element);
          if (fetchedColumns[index].columnType == kInventoryColumnTypes[4] || fetchedColumns[index].columnType == kInventoryColumnTypes[5])
            element.text = columnValues[index].first;
          else if(!(fetchedColumns[index].columnType == kInventoryColumnTypes[10] || fetchedColumns[index].columnType == kInventoryColumnTypes[11] || fetchedColumns[index].columnType == kInventoryColumnTypes[12] || fetchedColumns[index].columnType == kInventoryColumnTypes[13]))
              element.clear();
        });
      } else {
        String entryId = dbSheetValues.push().key ?? '';
        HashMap<String, dynamic> data = HashMap();
        for (int i = 0; i < fetchedColumns.length; i++) {
          data[fetchedColumns[i].id] = _columnControllers[i].text.trim();
          data['is_locked'] = 'false';
          data['locked_by_user'] = '';
          data['updated_by_id'] = await LocalSharedPreference().getEmailId();
          data['modified_date'] = getCurrentDateTime();
          data['updated_by_user'] = await LocalSharedPreference().getUserName();
        }
        await dbSheetValues.child(entryId).set(data);
        _columnControllers.forEach((element) {
          int index = _columnControllers.indexOf(element);
          if (fetchedColumns[index].columnType == kInventoryColumnTypes[4] || fetchedColumns[index].columnType == kInventoryColumnTypes[5])
            element.text = element.text;
          else if(!(fetchedColumns[index].columnType == kInventoryColumnTypes[10] || fetchedColumns[index].columnType == kInventoryColumnTypes[11] || fetchedColumns[index].columnType == kInventoryColumnTypes[12] || fetchedColumns[index].columnType == kInventoryColumnTypes[13]))
              element.clear();
        });
        dataGridController.scrollToRow(dataEntries.length + 0);
        _columnFocusNodes[0].requestFocus();
        selectedField = 0;
        if(fetchedColumns[0].isScannable){
          _columnControllers[0].text = await scanBarcode(context);
          if(fetchedColumns.length > 0){
            _columnFocusNodes[1].requestFocus();
            selectedField = 1;
          }
        }
      }
    }
  }

  @override
  void dispose() {
    // Dispose all text controllers
    for (TextEditingController controller in _columnControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  /// BOC: validateFormField
  /// PURPOSE: To validate the form field based on the column type.
  /// BY: Anurag Chauhan on 21-05-2024
  /// TASK ID: 148845
  /// [value] - The value of the form field
  /// [index] - The index of the form field
  String? validateFormField(String value, int index) {
    String columnType = fetchedColumns[index].columnType;

    if (fetchedColumns[index].isScannable && value.isEmpty) {
      return 'This field is required';
    }

    if (fetchedColumns[index].isUnique) {
      for (int i = 0; i < dataEntries.length; i++) {
        if (dataEntries[i][index] == value && !_isEditingRow) {
          return 'This value already exists';
        }
        if (_isEditingRow && dataEntries[i][index] == value && formIds[i] != formId) {
          return 'This value already exists';
        }
      }
    }

    if (value.isNotEmpty && columnType == 'Email') {
      if (!RegExp(r'^[a-zA-Z0-9_.+-]+@[a-zA-Z0-9-]+\.[a-zA-Z0-9-.]+$').hasMatch(value)) {
        return 'Invalid Email';
      }
    }
    if (columnType == 'Text' || columnType == 'Number' || columnType == 'E-mail' || columnType == 'Web') {
      return null;
    } else {
      if (value.isEmpty) {
        return 'This field is required';
      }
    }

    if (columnType == 'E-mail (Required)') {
      if (!RegExp(r'^[a-zA-Z0-9_.+-]+@[a-zA-Z0-9-]+\.[a-zA-Z0-9-.]+$').hasMatch(value)) {
        return 'Invalid Email';
      }
    }
    return null;
  }
}
