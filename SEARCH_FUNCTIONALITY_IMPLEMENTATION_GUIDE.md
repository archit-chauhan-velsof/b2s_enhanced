# Search Functionality Implementation Guide for Standard Sheet

## Overview
This guide provides step-by-step instructions to add search functionality to the Standard Sheet, replicating the search features available in Enterprise and Inventory (Pro+) sheets. The search functionality includes:
- Search input field in preview mode
- Colorful match highlighting (yellow for matches, blue for current match)
- Navigation buttons to move between matches
- Match counter display

## Sheet Types Comparison

### Enterprise Sheet
- **File**: `lib/screen/enterprise/data_entry_enterprise_sheet.dart`
- **Data Source**: `lib/screen/enterprise/table_data_source.dart`
- **Grid Type**: `SfDataGrid` (Syncfusion)
- **Search**: ✅ Available in preview mode
- **Use Case**: Enterprise-level sheets with Firebase backend

### Inventory/Pro+ Sheet
- **File**: `lib/screen/pro/data_entry_sheet.dart`
- **Data Source**: `lib/screen/pro/table_data_source.dart`
- **Grid Type**: `SfDataGrid` (Syncfusion)
- **Search**: ✅ Available in preview mode
- **Use Case**: Inventory management sheets with local SQLite database

### Standard Sheet (Current - To Be Updated)
- **File**: `lib/screen/standard/data_entry_sheet.dart`
- **Data Source**: ❌ None (uses DataTable)
- **Grid Type**: `DataTable` (Flutter built-in)
- **Search**: ❌ Not available
- **Use Case**: Basic sheets for standard users with local SQLite database

---

## Implementation Steps

### Step 1: Create Table Data Source File for Standard Sheet

**File to Create**: `lib/screen/standard/table_data_source.dart`

**Purpose**: This file will handle the data grid source for the standard sheet with search highlighting capabilities, similar to the inventory sheet implementation.

**Code to Add**:

```dart
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

import '../../model/standard/sheet_columns.dart';

/// BOC: DataSource for Standard Sheet
/// PURPOSE: This class is used to create the data source for the standard sheet.
/// BY: [Your Name] ON [Date]
/// TASK ID: [Task ID]
/// [dataEntries] is the list of data entries.
/// [fetchedColumns] is the list of fetched columns.
class DataSource extends DataGridSource {
  // BOC: Added attributes in the class to hold the matches and current selected match, By [Your Name] on [Date]
  DataSource({
    required this.dataEntries,
    required this.fetchedColumns,
    required this.highlightedCells,
    required this.currentMatchIndex,
  }) {
    buildDataGridRows();
  }

  List<List<String>> dataEntries;
  List<SheetColumns> fetchedColumns;
  List<DataGridRow> dataGridRows = [];
  List<RowColumnIndex> highlightedCells;
  int currentMatchIndex;
  // EOC: Added attributes in the class to hold the matches and current selected match, By [Your Name] on [Date]

  void buildDataGridRows() {
    dataGridRows = dataEntries.map<DataGridRow>((entry) {
      return DataGridRow(cells: [
        DataGridCell<String>(columnName: 'S. No.', value: (dataEntries.indexOf(entry) + 1).toString()),
        ...List.generate(entry.length, (index) {
          String columnName = index < fetchedColumns.length 
              ? fetchedColumns[index].columnName 
              : 'Column ${index + 1}';
          return DataGridCell<String>(
            columnName: columnName,
            value: entry[index],
          );
        }),
      ]);
    }).toList();
  }

  @override
  List<DataGridRow> get rows => dataGridRows;

  @override
  // BOC: Updated rowBuilder to show the searched matches and current search match highlighted, By [Your Name] on [Date]
  DataGridRowAdapter buildRow(DataGridRow row) {
    final rowIndex = dataGridRows.indexOf(row);

    return DataGridRowAdapter(
      cells: row.getCells().asMap().entries.map<Widget>((entry) {
        final cellIndex = entry.key;
        final cell = entry.value;

        // to skip S.No. Column
        final dataColumnIndex = cellIndex - 1;

        bool isMatch = false;
        bool isCurrentMatch = false;

        for (int i = 0; i < highlightedCells.length; i++) {
          final requiredCell = highlightedCells[i];
          if (requiredCell.rowIndex == rowIndex &&
              requiredCell.columnIndex == dataColumnIndex) {
            isMatch = true;
            isCurrentMatch = i == currentMatchIndex;
            break;
          }
        }

        Color? backgroundColor;
        if (isCurrentMatch) {
          backgroundColor = Colors.blue.shade200;
        } else if (isMatch) {
          backgroundColor = Colors.yellow.shade200;
        } else {
          backgroundColor = Colors.transparent;
        }

        return Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(color: backgroundColor),
          child: Text(
            cell.value.toString(),
            style: TextStyle(
              fontWeight:
              isCurrentMatch ? FontWeight.bold : FontWeight.normal,
              color: isCurrentMatch ? Colors.black : null,
            ),
          ),
        );
      }).toList(),
    );
  }
  // EOC: Updated rowBuilder to show the searched matches and current search match highlighted, By [Your Name] on [Date]

  Object? getValue(RowColumnIndex rowColumnIndex) {
    if (rowColumnIndex.rowIndex < dataEntries.length && 
        rowColumnIndex.columnIndex < dataEntries[rowColumnIndex.rowIndex].length) {
      return dataEntries[rowColumnIndex.rowIndex][rowColumnIndex.columnIndex];
    }
    return '';
  }

  void setValue(RowColumnIndex rowColumnIndex, Object? value) {
    if (rowColumnIndex.rowIndex < dataEntries.length && 
        rowColumnIndex.columnIndex < dataEntries[rowColumnIndex.rowIndex].length) {
      dataEntries[rowColumnIndex.rowIndex][rowColumnIndex.columnIndex] = value.toString();
      buildDataGridRows();
      notifyListeners();
    }
  }
}
```

---

### Step 2: Update Standard Sheet Data Entry File - Add Imports

**File**: `lib/screen/standard/data_entry_sheet.dart`

**Location**: At the top of the file, after existing imports (around line 10)

**Code to Add** (after line 9):
```dart
import 'package:syncfusion_flutter_datagrid/datagrid.dart';
import 'package:barcodetosheet/screen/standard/table_data_source.dart';
```

**Purpose**: Import Syncfusion DataGrid and the newly created table data source.

---

### Step 3: Update Standard Sheet Data Entry File - Add State Variables

**File**: `lib/screen/standard/data_entry_sheet.dart`

**Location**: Inside `_DataEntrySheetState` class, after existing state variables (after line 44)

**Code to Add** (after line 44):
```dart
  final _dataGridController = DataGridController();
  List<RowColumnIndex> selectedRows = [];
  int selectedRow = -1;
  late Map<String, double> columnWidths;
  int selectedTableRow = -1;
  bool _isFiltersApplied = false;
```

**Purpose**: 
- `_dataGridController`: Controls the SfDataGrid widget
- `selectedRows`: Stores all matching cell positions from search
- `selectedRow`: Index of currently selected match
- `columnWidths`: Tracks column widths for resizing
- `selectedTableRow`: Tracks selected table row
- `_isFiltersApplied`: Tracks if filters are active

---

### Step 4: Update Standard Sheet Data Entry File - Initialize Column Widths

**File**: `lib/screen/standard/data_entry_sheet.dart`

**Location**: Inside `getColumns()` method, after fetching columns (around line 66)

**Code to Add** (after line 66, before line 67):
```dart
      // Initialize column widths
      final widths = {
        for (var column in fetchedColumns) column.columnName: double.nan,
        'S. No.': double.nan,
      };
```

**Code to Update** (in the `setState` block around line 76):
```dart
      setState(() {
        columnWidths = widths;
        dataEntries = data;
        print('Data Entries: $dataEntries');
      });
```

**Purpose**: Initialize column widths map for the data grid.

---

### Step 5: Update Standard Sheet Data Entry File - Update togglePreview Method

**File**: `lib/screen/standard/data_entry_sheet.dart`

**Location**: Inside `togglePreview()` method (around line 86)

**Current Code** (lines 86-90):
```dart
  void togglePreview() {
    setState(() {
      _isPreview = !_isPreview;
    });
  }
```

**Replace With**:
```dart
  void togglePreview() {
    setState(() {
      _isPreview = !_isPreview;
      selectedRows = [];
      selectedRow = -1;
    });
  }
```

**Purpose**: Reset search state when toggling preview mode.

---

### Step 6: Update Standard Sheet Data Entry File - Replace DataTable with SfDataGrid

**File**: `lib/screen/standard/data_entry_sheet.dart`

**Location**: Inside `build()` method, replace the `Expanded` widget containing `ListView` and `DataTable` (lines 263-305)

**Current Code** (lines 263-305):
```dart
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
```

**Replace With**:
```dart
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
                      // BOC: Updated the datasource constructor, for initializing the new attributes for search highlight, By [Your Name] [Date]
                      source: DataSource(
                          dataEntries: dataEntries,
                          fetchedColumns: fetchedColumns,
                          highlightedCells: selectedRows,
                          currentMatchIndex: selectedRow,),
                      // EOC: Updated the datasource constructor, for initializing the new attributes for search highlight, By [Your Name] [Date]
                      columns: [
                        GridColumn(
                            width: columnWidths['S. No.'] ?? double.nan,
                            minimumWidth: 30.0,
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
                            width: columnWidths[column.columnName] ?? double.nan,
                            minimumWidth: 30.0,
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
                              dataEntries[details.rowColumnIndex.rowIndex - 1].first,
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
```

**Purpose**: 
- Replace DataTable with SfDataGrid for better functionality
- Add search UI in preview mode
- Add navigation buttons and match counter
- Configure data grid with proper columns and event handlers

---

### Step 7: Update Standard Sheet Data Entry File - Maintain Form IDs Separately

**File**: `lib/screen/standard/data_entry_sheet.dart`

**Location**: Inside `_DataEntrySheetState` class, add new state variable (after line 44, with other new variables from Step 3)

**Code to Add** (after the variables added in Step 3):
```dart
  List<String> formIds = [];
```

**Location**: Inside `getColumns()` method, after fetching data (around line 75)

**Current Code** (line 75):
```dart
      final data = await DynamicTables.getAllRecordsOfSheet(db, widget.sheetId.toString());
```

**Code to Add** (after line 75, before setState):
```dart
      // Extract form IDs and data separately
      // The first element of each row is the form ID (_id column from database)
      final processedData = <List<String>>[];
      final ids = <String>[];
      
      for (var row in data) {
        if (row.isNotEmpty) {
          ids.add(row[0]); // First element is form ID
          // Skip the first element (form ID) for display
          processedData.add(row.length > 1 ? row.sublist(1) : []);
        }
      }
```

**Code to Update** (in setState, replace `dataEntries = data;`):
```dart
        dataEntries = processedData;
        formIds = ids;
```

**Purpose**: Standard sheet stores form ID as the first element in each row (from `_id` column). We need to:
- Extract form IDs into a separate list for edit/delete operations
- Remove form IDs from data entries for display (since S. No. column will be auto-generated by SfDataGrid)

---

### Step 8: Update Standard Sheet Data Entry File - Add Search Handler Method

**File**: `lib/screen/standard/data_entry_sheet.dart`

**Location**: Before the `dispose()` method (around line 408)

**Code to Add** (after line 406, before `@override void dispose()`):
```dart
  // BOC: Search functionality handler, By [Your Name] on [Date]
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
  // EOC: Search functionality handler, By [Your Name] on [Date]

  // BOC: Row navigation handler for search matches, By [Your Name] on [Date]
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
  // EOC: Row navigation handler for search matches, By [Your Name] on [Date]
```

**Purpose**: 
- `_handleSearch`: Searches through all data entries and highlights matches
- `_handleRowNavigation`: Navigates between search matches using previous/next buttons

---

### Step 9: Update Standard Sheet Data Entry File - Update dispose Method

**File**: `lib/screen/standard/data_entry_sheet.dart`

**Location**: Inside `dispose()` method (around line 408)

**Current Code** (lines 408-415):
```dart
  @override
  void dispose() {
    // Dispose all text controllers
    for (TextEditingController controller in _columnControllers) {
      controller.dispose();
    }
    super.dispose();
  }
```

**Replace With**:
```dart
  @override
  void dispose() {
    // Dispose all text controllers
    for (TextEditingController controller in _columnControllers) {
      controller.dispose();
    }
    // Dispose focus nodes
    for (FocusNode node in _focusNodes) {
      node.dispose();
    }
    // Dispose data grid controller
    _dataGridController.dispose();
    super.dispose();
  }
```

**Purpose**: Properly dispose of all resources including focus nodes and data grid controller.

---

### Step 10: Update Standard Sheet Data Entry File - Fix _editOrDeleteData Method

**File**: `lib/screen/standard/data_entry_sheet.dart`

**Location**: Inside `_editOrDeleteData()` method (around line 347)

**Current Code** (lines 347-370):
```dart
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
```

**Replace With**:
```dart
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
        await DynamicTables.deleteAllRecordsOfForm(db, widget.sheetId.toString(), formId);
      } catch (e, stackTrace) {
        print('Error deleting data: $e');
        Sentry.captureException(e, stackTrace: stackTrace);
      }
      final data = await DynamicTables.getAllRecordsOfSheet(db, widget.sheetId.toString());
      // Extract form IDs and data separately (same as in getColumns)
      final processedData = <List<String>>[];
      final ids = <String>[];
      
      for (var row in data) {
        if (row.isNotEmpty) {
          ids.add(row[0]);
          processedData.add(row.length > 1 ? row.sublist(1) : []);
        }
      }
      setState(() {
        dataEntries = processedData;
        formIds = ids;
      });
    }
    selectedTableRow = -1;
  }
```

**Purpose**: 
- Fix data indexing (remove `+ 1` since form ID is no longer in dataEntries)
- Add preview mode handling
- Process data after deletion to match the structure
- Reset selected table row

---

### Step 11: Update Standard Sheet Data Entry File - Fix _onAddData Method

**File**: `lib/screen/standard/data_entry_sheet.dart`

**Location**: Inside `_onAddData()` method (around line 372)

**Current Code** (lines 372-405):
```dart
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
```

**Replace With**:
```dart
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
          List<String> updatedRow = _columnControllers.map((e) => e.text).toList();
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
        setState(() {
          dataEntries.add(_columnControllers.map((e) => e.text).toList());
          formIds.add(lastInsertedId.toString());
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _dataGridController.scrollToRow(dataEntries.length + 0);
        });

        _columnControllers.forEach((element) {
          element.clear();
        });
        _focusNodes[0].requestFocus();
        setState(() {});
      }
    }
  }
```

**Purpose**: 
- Remove form ID from data entries (no longer needed in display)
- Add scroll to new row after insertion
- Fix data structure consistency

---

### Step 12: Update Standard Sheet Data Entry File - Update FloatingActionButton for Edit

**File**: `lib/screen/standard/data_entry_sheet.dart`

**Location**: Inside `build()` method, FloatingActionButton section (around line 319)

**Current Code** (lines 319-324):
```dart
                      FloatingActionButton(
                        onPressed: () {},
                        tooltip: 'Reset',
                        child: Icon(Icons.edit),
                        heroTag: 'reset_data',
                      ),
```

**Replace With**:
```dart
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
```

**Purpose**: Enable edit functionality when a row is selected. Uses `formIds` list to get the form ID for the selected row.

**Note**: Also update the `onCellLongPress` handler in the SfDataGrid to use `formIds`:
```dart
onCellLongPress: (details) {
  if (details.rowColumnIndex.rowIndex != 0 &&
      !_isFiltersApplied) {
    _editOrDeleteData(
        formIds[details.rowColumnIndex.rowIndex - 1],
        details.rowColumnIndex.rowIndex);
  }
},
```

---

## Important Notes

### Data Structure Considerations

1. **Form ID Storage**: The standard sheet stores form IDs as the first element in each row returned by `DynamicTables.getAllRecordsOfSheet()`. The structure is: `[formId, column1, column2, ...]`
   - Form IDs are extracted into a separate `formIds` list for edit/delete operations
   - Form IDs are removed from `dataEntries` for display (since S. No. column is auto-generated)

2. **Index Adjustments**: After removing form IDs from `dataEntries`, ensure all array accesses are adjusted:
   - In `_editOrDeleteData`: Use `dataEntries[row - 1][i]` instead of `dataEntries[row - 1][i + 1]`
   - In `onCellLongPress` and FloatingActionButton: Use `formIds[selectedTableRow - 1]` to get the form ID
   - When adding new data: Add the new form ID to `formIds` list after insertion

### Testing Checklist

After implementation, test the following:

- [ ] Search field appears in preview mode
- [ ] Search highlights all matching cells in yellow
- [ ] Current match is highlighted in blue
- [ ] Match counter displays correctly (e.g., "1/5")
- [ ] Previous/Next buttons navigate between matches
- [ ] Search works with empty query (clears highlights)
- [ ] Search is case-insensitive
- [ ] Data grid displays correctly with all columns
- [ ] Column resizing works
- [ ] Edit/Delete functionality still works
- [ ] Add new data functionality still works
- [ ] Preview toggle works correctly
- [ ] No memory leaks (check dispose methods)

### Dependencies

Ensure the following package is in `pubspec.yaml`:
```yaml
dependencies:
  syncfusion_flutter_datagrid: ^[version]
```

Check the existing `pubspec.yaml` to see the current version used by enterprise/inventory sheets.

---

## Summary

This implementation guide replicates the search functionality from Enterprise and Inventory sheets to the Standard sheet. The main changes include:

1. Creating a new `table_data_source.dart` file for standard sheets
2. Replacing `DataTable` with `SfDataGrid`
3. Adding search UI components (TextField, navigation buttons, match counter)
4. Implementing search logic with colorful highlighting
5. Updating data handling to work with the new grid structure

The search functionality will work exactly like in Enterprise and Inventory sheets, providing a consistent user experience across all sheet types.

