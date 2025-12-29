import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/common/constants.dart';
import 'package:barcodetosheet/database/database_helper.dart';
import 'package:barcodetosheet/database/dynamic_inventory_tables.dart';
import 'package:barcodetosheet/database/dynamic_tables.dart';
import 'package:barcodetosheet/database/table_inventory_sheets_column_type.dart';
import 'package:barcodetosheet/database/table_inventory_sheets_columns.dart';
import 'package:barcodetosheet/screen/common/custom_app_bar.dart';
import 'package:barcodetosheet/screen/pro/table_data_source.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:sqflite/sqflite.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

import '../common/custom_form.dart';

/// BOC: Custom Exception for integer overflow
/// PURPOSE: To handle cases where calculated field values exceed integer limits
/// BY: Code Review Fix on 27-12-2025
class OverflowException implements Exception {
  final String message;
  OverflowException(this.message);

  @override
  String toString() => 'OverflowException: $message';
}
/// EOC: Custom Exception

/// BOC: Data Entry Sheet
/// PURPOSE: To create a Data Entry Sheet for the user to enter data.
/// BY: Anurag Chauhan on 22-04-2024
/// TASK ID: 148845
class InventoryDataEntrySheet extends StatefulWidget {
  final int sheetId;
  final String sheetName;
  final bool isPreview;
  //BOC: Adding new mode for scanning entry, By Archit on 19-12-2025
  final bool isScanningMode;
  //EOC: Adding new mode for scanning entry, By Archit on 19-12-2025


  const InventoryDataEntrySheet({
    Key? key,
    required this.sheetId,
    required this.sheetName,
    required this.isPreview,
    this.isScanningMode = false
  }) : super(key: key);

  @override
  _InventoryDataEntrySheetState createState() => _InventoryDataEntrySheetState();
}

class _InventoryDataEntrySheetState extends State<InventoryDataEntrySheet> {
  late List<TextEditingController> _columnControllers;
  late List<FocusNode> _columnFocusNodes;
  late List<InventorySheetColumn> fetchedColumns;
  List<List<String>> columnValues = [];
  late Database db;
  late List<List<String>> dataEntries;
  final DatabaseHelper databaseHelper = DatabaseHelper();
  bool _isEditingRow = false;
  final _formKey = GlobalKey<FormState>();
  List<String> formIds = [];
  String formId = "";
  bool _isPreview = false;
  int row = -1;
  int selectedField = -1;
  final _dataGridController = DataGridController();
  List<RowColumnIndex> selectedRows = [];
  int selectedRow = -1;
  late Map<String, double> columnWidths;
  int selectedTableRow = -1;
  bool _isFiltersApplied = false;
  // BOC: For details of calculated field, depending column and rule By Archit on 19-12-2025
  int? calculatedFieldIndex;
  int? calculatedFieldDepColumnIndex;
  int calculatedFieldRule = 0;
  String? calculatedFieldColumnId;
  bool _isScanningMode = false;
  // EOC: For details of calculated field, depending column and rule By Archit on 19-12-2025

  @override
  void initState() {
    super.initState();
    _columnControllers = [];
    _columnFocusNodes = [];
    fetchedColumns = [];
    dataEntries = [];
    // Getting scanning mode from the widget by Archit on 19-12-2025
    _isScanningMode = widget.isScanningMode;
    _isPreview = widget.isPreview;
    _initializeData();
  }

  Future<void> _initializeData() async {
    try {
      await getData();
    } catch (e, stackTrace) {
      print('Error initializing data: $e');
      await Sentry.captureException(e, stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error loading data. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> getData() async {
    try {
      db = (await databaseHelper.database)!;

      // Fetch columns
      final columns =
          await TableInventorySheetsColumns.fetchAllSheetColumnsOfSheet(
              db, widget.sheetId.toString());

      // Initialize column widths
      final widths = {
        for (var column in columns) column.columnName: double.nan,
        'S. No.': double.nan,
      };

      // Initialize controllers and focus nodes
      final controllers = List.generate(
        columns.length,
        (_) => TextEditingController(),
      );

      final focusNodes = List.generate(
        columns.length,
        (_) => FocusNode(),
      );

      // Initialize column values
      final values = List.generate(columns.length, (_) => <String>[]);

      // Fetch column type values
      for (int i = 0; i < columns.length; i++) {
        if (columns[i].columnType == kInventoryColumnTypes[4] ||
            columns[i].columnType == kInventoryColumnTypes[5]) {
          final typeValues =
              await TableInventorySheetsColumnType.fetchAllValuesOfColumnByID(
                  db, columns[i].id);
          values[i] = typeValues.map((e) => e.columnValue).toList();
          if (values[i].isNotEmpty) {
            controllers[i].text = values[i].first;
          }
        }
      }
      //BOC: to find calculated column after column types has been fetched, By Archit on 19-12-2025
      // Code Review Fix: Removed debug print statements - 28-12-2025
      for (int i = 0; i < columns.length; i++) {
        if (columns[i].calculationRule != 0) {
          calculatedFieldIndex = i;
          calculatedFieldColumnId = columns[i].id;
          calculatedFieldRule = columns[i].calculationRule;
          String depColumnId = columns[i].calculationDepColumn.toString();
          for (int j = 0; j < columns.length; j++) {
            if (columns[j].id == depColumnId) {
              calculatedFieldDepColumnIndex = j;
              break;
            }
          }
          break; // as only one calculated field is there
        }
      }
      //EOC: to find calculated column after column types has been fetched, By Archit on 19-12-2025

      // Fetch data entries
      final data = await DynamicInventoryTables.getAllRecords(
          db, widget.sheetId.toString());

      final ids = data.map((record) {
        final id = record.first;
        record.removeAt(0);
        return id;
      }).toList();

      // Ensure data consistency - make sure each row has the correct number of columns
      for (var row in data) {
        // If a row has fewer columns than expected, pad with empty strings
        while (row.length < columns.length) {
          row.add('');
        }
        // If a row has more columns than expected, truncate it
        if (row.length > columns.length) {
          row = row.sublist(0, columns.length);
        }
      }

      if (mounted) {
        setState(() {
          fetchedColumns = columns;
          columnWidths = widths;
          _columnControllers = controllers;
          _columnFocusNodes = focusNodes;
          columnValues = values;
          dataEntries = data;
          formIds = ids;
        });
      }
    } catch (e, stackTrace) {
      print('Error fetching data: $e');
      print('Stack Trace: $stackTrace');
      await Sentry.captureException(e, stackTrace: stackTrace);
      rethrow; // Rethrow to be caught by _initializeData
    }
  }

  /// BOC: barcode scan in scanning mode
  /// PURPOSE: To update calculated field when barcode is scanned without intervention of save button
  /// BY: Archit on 19-12-2025
  /// MODIFIED: Fixed race condition and added overflow protection - Code Review Fix on 27-12-2025
  Future<void> _handleBarcodeScan(String barcodeValue) async {
    if (calculatedFieldIndex == null || calculatedFieldDepColumnIndex == null) {
      return;
    }

    // Constants for overflow protection
    const int MAX_INT_VALUE = 2147483647; // Max 32-bit signed integer
    const int MIN_INT_VALUE = -2147483648; // Min 32-bit signed integer

    try {
      // First, find the row with matching barcode
      List<List<String>> allData = await DynamicInventoryTables.getAllRecords(
          db, widget.sheetId.toString());

      List<String> formIds = [];
      allData.forEach((row) {
        formIds.add(row.first);
        row.removeAt(0);
      });

      // Find row with matching barcode in dependent column
      int? foundRowIndex;
      String? foundFormId;

      // BOC: Fix for GitHub Issue #9 - Check BOTH bounds BEFORE comparing barcode
      // This ensures we don't throw errors when a valid row exists later in the data
      for (int i = 0; i < allData.length; i++) {
        // Check both bounds first before any comparison
        if (allData[i].length > calculatedFieldDepColumnIndex! &&
            allData[i].length > calculatedFieldIndex!) {
          // Now safe to compare barcode value
          if (allData[i][calculatedFieldDepColumnIndex!] == barcodeValue) {
            foundRowIndex = i;
            foundFormId = formIds[i];
            break;
          }
        }
        // Skip rows with insufficient columns silently - they may have data integrity issues
      }
      // EOC: Fix for GitHub Issue #9

      if (foundRowIndex == null || foundFormId == null) {
        // BOC: Fix for GitHub Issue #15 - Improved error message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Barcode "$barcodeValue" not found. In Scanning Mode, you can only update existing entries. '
                'To add new items, switch to Normal Mode first.'
              ),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 5),
            ),
          );
        }
        // EOC: Fix for GitHub Issue #15
        // Clearing the entered barcode
        _columnControllers[calculatedFieldDepColumnIndex!].clear();
        return;
      }

      // BOC: Use transaction for atomic read-modify-write to prevent race conditions
      // This ensures that concurrent scans don't overwrite each other's updates
      int currentValue = 0;
      int newValue = 0;

      await db.transaction((txn) async {
        // Read current value with row lock
        String fieldName = 'field_${calculatedFieldColumnId!}';
        List<Map<String, dynamic>> result = await txn.rawQuery(
          'SELECT $fieldName FROM Inventory_${widget.sheetId} WHERE _id = ?',
          [foundFormId],
        );

        if (result.isEmpty) {
          throw StateError('Row with ID $foundFormId not found');
        }

        // Get current calculated field value
        String currentValueStr = result.first[fieldName]?.toString() ?? '0';
        try {
          currentValue = int.parse(currentValueStr);
        } catch (e) {
          currentValue = 0;
        }

        // Calculate new value with help of the rule stored in the database
        newValue = currentValue + calculatedFieldRule;

        // BOC: Overflow protection - Code Review Fix on 27-12-2025
        if (newValue > MAX_INT_VALUE) {
          throw OverflowException('Value would exceed maximum limit ($MAX_INT_VALUE). Current: $currentValue, Rule: $calculatedFieldRule');
        }
        if (newValue < MIN_INT_VALUE) {
          throw OverflowException('Value would go below minimum limit ($MIN_INT_VALUE). Current: $currentValue, Rule: $calculatedFieldRule');
        }
        // EOC: Overflow protection

        // Update the calculated field in database
        await txn.update(
          'Inventory_${widget.sheetId}',
          {fieldName: newValue.toString()},
          where: '_id = ?',
          whereArgs: [foundFormId],
        );
      });
      // EOC: Transaction-based atomic update

      // Update calculation frequency
      await _incrementCalculationFrequency();

      // Refresh data
      final data = await DynamicInventoryTables.getAllRecords(
          db, widget.sheetId.toString());
      formIds.clear();
      data.forEach((element) {
        formIds.add(element.first);
        element.removeAt(0);
      });

      if (mounted) {
        setState(() {
          dataEntries = data;
          this.formIds = formIds;
        });

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Updated "$calculatedFieldName" from $currentValue to $newValue'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );

        // Clear the barcode field
        _columnControllers[calculatedFieldDepColumnIndex!].clear();
      }
    } on OverflowException catch (e) {
      // BOC: Better error handling for overflow - Code Review Fix on 27-12-2025
      print('Overflow error: $e');
      await Sentry.captureException(e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cannot update: Value would be too large or too small'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
        _columnControllers[calculatedFieldDepColumnIndex!].clear();
      }
      // EOC: Better error handling
    } on StateError catch (e) {
      // BOC: Better error handling for state errors - Code Review Fix on 27-12-2025
      print('State error: $e');
      await Sentry.captureException(e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Data integrity error: ${e.message}'),
            backgroundColor: Colors.red,
          ),
        );
        _columnControllers[calculatedFieldDepColumnIndex!].clear();
      }
      // EOC: Better error handling
    } catch (e, stackTrace) {
      print('Error handling barcode scan: $e');
      await Sentry.captureException(e, stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating calculated field. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
        _columnControllers[calculatedFieldDepColumnIndex!].clear();
      }
    }
  }

  /// BOC: Increment calculation frequency
  /// PURPOSE: To track usage for subscription enforcement
  /// BY: Archit on 19-12-2025
  /// MODIFIED: Improved SQL query safety and error handling - Code Review Fix on 27-12-2025
  ///
  /// NOTE (GitHub Issue #14): This method tracks how many times the calculated field
  /// feature is used. The frequency counter is incremented but NOT currently enforced.
  /// Future options:
  /// 1. Implement trial limit (e.g., 50 free calculations, then require purchase)
  /// 2. Remove frequency tracking entirely if not needed (reduces DB writes)
  /// 3. Use for analytics/usage reporting only
  ///
  /// Currently leaving as-is for future business decision on monetization strategy.
  Future<void> _incrementCalculationFrequency() async {
    if (calculatedFieldColumnId == null) return;
    // TODO (GitHub Issue #14): Implement subscription/trial limit check here
    // Example: if (!isSubscribed && currentFrequency >= TRIAL_LIMIT) showPaywall();
    try {
      // First, get the current frequency value to ensure safe increment
      List<Map<String, dynamic>> result = await db.query(
        TableInventorySheetsColumns.tableName,
        columns: [TableInventorySheetsColumns.calculation_frequency_column],
        where: '${TableInventorySheetsColumns.getId} = ?',
        whereArgs: [calculatedFieldColumnId],
      );

      if (result.isEmpty) {
        print('Warning: Calculated field column ID $calculatedFieldColumnId not found');
        return;
      }

      int currentFrequency = result.first[TableInventorySheetsColumns.calculation_frequency_column] as int? ?? 0;
      int newFrequency = currentFrequency + 1;

      // Update with parameterized query for safety
      await db.update(
        TableInventorySheetsColumns.tableName,
        {TableInventorySheetsColumns.calculation_frequency_column: newFrequency},
        where: '${TableInventorySheetsColumns.getId} = ?',
        whereArgs: [calculatedFieldColumnId],
      );
    } catch (e, stackTrace) {
      print('Error incrementing calculation frequency: $e');
      await Sentry.captureException(e, stackTrace: stackTrace);
      // Don't rethrow - this is a non-critical operation
    }
  }
  /// EOC

  // Helper to get calculated field name
  String get calculatedFieldName {
    if (calculatedFieldIndex != null && calculatedFieldIndex! < fetchedColumns.length) {
      return fetchedColumns[calculatedFieldIndex!].columnName;
    }
    return 'Calculated Field';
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
        appBar: CustomAppBar(
          isPreview: _isPreview,
          sheetName: widget.sheetName,
          sheetId: widget.sheetId.toString(),
          togglePreview: togglePreview,
          kAppType: kAppType2,
        ),
        body: fetchedColumns.isNotEmpty
            ? Column(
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
                        validateFormField: validateFormField,
                        //BOC: to send flags and calculated field details to form to show only scanner and calculated field in scanning mode
                        isScanningMode: _isScanningMode,
                        calculatedFieldIndex: calculatedFieldIndex,
                        calculatedFieldDepColumnIndex: calculatedFieldDepColumnIndex,
                        onBarcodeScanned: _isScanningMode ? _handleBarcodeScan : null,
                        calculatedFieldRule: calculatedFieldRule,
                        sheetId: widget.sheetId.toString(),
                        db: db),
                        //EOC: to send flags and calculated field details to form to show only scanner and calculated field in scanning mode
                  if (_isPreview)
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
                                onChanged: _handleSearch,
                              ),
                            ),
                          ),
                          Text('${selectedRow + 1}/${selectedRows.length}'),
                          IconButton(
                              onPressed: () {
                                _handleRowNavigation(false);
                              },
                              icon: Icon(Icons.skip_previous)),
                          IconButton(
                              onPressed: () {
                                _handleRowNavigation(true);
                              },
                              icon: Icon(Icons.skip_next)),
                        ],
                      )),
                    ),
                  Expanded(
                    flex: 4,
                    child: SfDataGrid(
                      controller: _dataGridController,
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
                          if (columnWidths.isNotEmpty)
                            columnWidths[details.column.columnName] =
                                details.width;
                        });
                        return true;
                      },
                      headerRowHeight: 50.0,
                      source: DataSource(
                          dataEntries: dataEntries,
                          fetchedColumns: fetchedColumns),
                      columns: [
                        GridColumn(
                            width: columnWidths['S. No.']!,
                            label: Align(
                              child: Text(
                                ' S. No.',
                                textAlign: TextAlign.left,
                              ),
                              alignment: Alignment.centerLeft,
                            ),
                            columnName: 'S. No.'),
                        ...fetchedColumns.map(
                          (column) => GridColumn(
                            width: columnWidths[column.columnName]!,
                            label: Align(
                              child: Text(
                                column.columnName,
                                textAlign: TextAlign.center,
                              ),
                              alignment: Alignment.centerLeft,
                            ),
                            columnName: column.columnName,
                            allowEditing: true,
                          ),
                        ),
                      ],
                      onCellLongPress: (details) {
                        if (details.rowColumnIndex.rowIndex != 0 &&
                            !_isFiltersApplied) {
                          _editOrDeleteData(
                              formIds[details.rowColumnIndex.rowIndex - 1],
                              details.rowColumnIndex.rowIndex);
                        }
                      },
                      onCellTap: (details) {
                        if (details.rowColumnIndex.rowIndex != 0 &&
                            !_isFiltersApplied) {
                          selectedTableRow = details.rowColumnIndex.rowIndex;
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
                      onPressed: () {
                        if (selectedTableRow != -1)
                          _editOrDeleteData(
                              formIds[selectedTableRow - 1], selectedTableRow);
                      },
                      tooltip: 'Edit',
                      child: Icon(Icons.edit),
                      heroTag: 'edit_data',
                    ),
                    FloatingActionButton(
                      onPressed: () async {
                        if (selectedField == -1) return;
                        _columnControllers[selectedField].text =
                            await scanBarcode(context);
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
      setState(() {
        if (_isPreview) {
          _dataGridController.scrollToRow(row - 1);
          _isPreview = false;
        }
        _isEditingRow = true;
        this.formId = formId;
        this.row = row;
        for (int i = 0; i < fetchedColumns.length; i++) {
          _columnControllers[i].text = dataEntries[row - 1][i];
        }
      });
    } else if (result == 'delete') {
      try {
        await DynamicInventoryTables.deleteAllRecords(
            db, widget.sheetId.toString(), formId);
      } catch (e, stackTrace) {
        print('Error deleting data: $e');
        Sentry.captureException(e, stackTrace: stackTrace);
      }
      final data = await DynamicInventoryTables.getAllRecords(
          db, widget.sheetId.toString());
      formIds.clear();
      data.forEach((element) {
        formIds.add(element.first);
        element.removeAt(0);
      });
      setState(() {
        dataEntries = data;
      });
    }
    selectedTableRow = -1;
  }

  _onAddData() async {
    if (_formKey.currentState!.validate()) {
      List<FieldIds> fieldIdsArrayList = [];
      for (int i = 0; i < fetchedColumns.length; i++) {
        fieldIdsArrayList.add(FieldIds(
            widget.sheetId.toString(),
            int.parse(fetchedColumns[i].id),
            _columnControllers[i].text.trim()));
      }
      if (_isEditingRow) {
        await DynamicInventoryTables.updateAllFormData(
            db, fieldIdsArrayList, formId);
        setState(() {
          List<String> updatedRow = [];
          updatedRow.addAll(_columnControllers.map((e) => e.text).toList());
          dataEntries[row - 1] = updatedRow;
          _isEditingRow = false;
          row = -1;
          formId = '';
          _columnControllers.forEach((element) {
            int index = _columnControllers.indexOf(element);
            if (fetchedColumns[index].columnType == kInventoryColumnTypes[4] ||
                fetchedColumns[index].columnType == kInventoryColumnTypes[5])
              element.text = columnValues[index].first;
            else if(!(fetchedColumns[index].columnType == kInventoryColumnTypes[10] || fetchedColumns[index].columnType == kInventoryColumnTypes[11] || fetchedColumns[index].columnType == kInventoryColumnTypes[12] || fetchedColumns[index].columnType == kInventoryColumnTypes[13]))
              element.clear();
          });
        });
      } else {
        await DynamicInventoryTables.insertAllFormDataToDatabase(
            db, widget.sheetId.toString(), fieldIdsArrayList);
        int lastInsertedID = await DynamicInventoryTables.getLastInsertedFormId(
            db, widget.sheetId.toString());
        // Update data entries and form IDs
        setState(() {
          dataEntries.add(_columnControllers.map((e) => e.text).toList());
          formIds.add(lastInsertedID.toString());
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _dataGridController.scrollToRow(dataEntries.length + 0);
        });

        _columnControllers.forEach((element) {
          int index = _columnControllers.indexOf(element);
          if (fetchedColumns[index].columnType == kInventoryColumnTypes[4] ||
              fetchedColumns[index].columnType == kInventoryColumnTypes[5])
            element.text = element.text;
          else if(!(fetchedColumns[index].columnType == kInventoryColumnTypes[10] || fetchedColumns[index].columnType == kInventoryColumnTypes[11] || fetchedColumns[index].columnType == kInventoryColumnTypes[12] || fetchedColumns[index].columnType == kInventoryColumnTypes[13]))
              element.clear();
        });
        setState(() {});
        _columnFocusNodes[0].requestFocus();
        selectedField = 0;
        if (fetchedColumns[0].isScannable) {
          _columnControllers[0].text = await scanBarcode(context);
          if (fetchedColumns.length > 0) {
            _columnFocusNodes[1].requestFocus();
          }
        }
      }
    }
  }

  @override
  void dispose() {
    // Clean up controllers and focus nodes
    for (var controller in _columnControllers) {
      controller.dispose();
    }
    for (var node in _columnFocusNodes) {
      node.dispose();
    }
    _dataGridController.dispose();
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

    if (fetchedColumns[index].isUnique && value.isEmpty) {
      return 'This field is required';
    }

    if (fetchedColumns[index].isUnique) {
      for (int i = 0; i < dataEntries.length; i++) {
        if (dataEntries[i][index] == value && !_isEditingRow) {
          return 'This value already exists';
        }
        if (_isEditingRow &&
            dataEntries[i][index] == value &&
            dataEntries[i][0] != formId) {
          return 'This value already exists';
        }
      }
    }

    if (value.isNotEmpty && columnType == 'Email') {
      if (!RegExp(r'^[a-zA-Z0-9_.+-]+@[a-zA-Z0-9-]+\.[a-zA-Z0-9-.]+$')
          .hasMatch(value)) {
        return 'Invalid Email';
      }
    }
    if (columnType == 'Text' ||
        columnType == 'Number' ||
        columnType == 'E-mail' ||
        columnType == 'Web') {
      return null;
    } else {
      if (value.isEmpty) {
        return 'This field is required';
      }
    }

    if (columnType == 'E-mail (Required)') {
      if (!RegExp(r'^[a-zA-Z0-9_.+-]+@[a-zA-Z0-9-]+\.[a-zA-Z0-9-.]+$')
          .hasMatch(value)) {
        return 'Invalid Email';
      }
    }
    return null;
  }

  void _handleSearch(String value) {
    setState(() {
      selectedRows = [];
      selectedRow = -1;

      if (value.isEmpty) return;

      for (int i = 0; i < dataEntries.length; i++) {
        for (int j = 0; j < fetchedColumns.length; j++) {
          if (dataEntries[i][j].toLowerCase().contains(value.toLowerCase())) {
            selectedRows.add(RowColumnIndex(i, j));
          }
        }
      }

      if (selectedRows.isNotEmpty) {
        selectedRow = 0;
        _dataGridController.scrollToRow(selectedRows[0].rowIndex.toDouble());
      }
    });
  }

  void _handleRowNavigation(bool next) {
    if (selectedRows.isEmpty) return;

    setState(() {
      if (next && selectedRow < selectedRows.length - 1) {
        selectedRow++;
      } else if (!next && selectedRow > 0) {
        selectedRow--;
      }
      _dataGridController
          .scrollToRow(selectedRows[selectedRow].rowIndex.toDouble());
    });
  }
}
