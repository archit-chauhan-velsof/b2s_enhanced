import 'dart:collection';

import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/common/constants.dart';
import 'package:barcodetosheet/database/database_helper.dart';
import 'package:barcodetosheet/database/dynamic_inventory_tables.dart';
import 'package:barcodetosheet/database/table_inventory_sheets_columns.dart';
import 'package:barcodetosheet/helper/local_shared_preferences.dart';
// BOC: Import for subscription check - Fix for GitHub Issue #7
import 'package:barcodetosheet/provider/in_app_billing_provider.dart';
import 'package:provider/provider.dart';
// EOC: Import for subscription check
import 'package:flutter/material.dart';
import 'package:barcodetosheet/database/table_inventory_sheets_column_type.dart';
import 'package:sqflite/sqflite.dart';
import '../../database/table_inventory_sheets.dart';

/// BOC: Add or Edit Screen for Standard Users.
/// PURPOSE: It is used for Creating or Edit Sheets with Column Names.
/// BY: Anurag Chauhan On 19-04-2024
/// TASK ID: 148845
class AddOrEditInventorySheetScreen extends StatefulWidget {
  static const route = 'add_or_edit_inventory_sheet';
  final String sheetName;
  final int sheetId;

  const AddOrEditInventorySheetScreen({Key? key, required this.sheetName, required this.sheetId}) : super(key: key);

  @override
  _AddOrEditInventorySheetScreenState createState() => _AddOrEditInventorySheetScreenState();
}

class _AddOrEditInventorySheetScreenState extends State<AddOrEditInventorySheetScreen> {
  TextEditingController _sheetNameController = TextEditingController();
  List<TextEditingController> _columnControllers = [];
  List<bool> _isColumnScan = [];
  List<bool> _isColumnUnique = [];
  List<String> _columnTypes = [];
  List<FocusNode> _columnFocusNodes = [];
  List<InventorySheetColumn> fetchedColumns = [];
  List<List<String>> _columnValues = [];
  // Holds calculation rule value per column (0 = not calculated, +n/-n apply rule)
  List<int> _calculationRules = [];
  // Holds dependent scannable column id/index per column (0/-1 means none)
  List<int> _calculationDeps = [];
  // BOC: Removed calculatedFieldValues map - Fix for GitHub Issue #13
  // The map was populated but never used anywhere in the codebase
  // EOC: Removed dead code
  DatabaseHelper databaseHelper = DatabaseHelper();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    getData();
  }

  /// BOC: Fetching the data from the database.
  /// PURPOSE: To fetch the data from the database and set the values to the controllers for editing.
  /// BY: Anurag Chauhan ON 22-04-2024
  /// TASK ID: 148845
  Future<void> getData() async {
    if (widget.sheetId != -1) {
      Database db = (await databaseHelper.database)!;
      fetchedColumns = await TableInventorySheetsColumns.fetchAllSheetColumnsOfSheet(db, widget.sheetId.toString());
      for (int i = 0; i < fetchedColumns.length; i++) {
        final controller = TextEditingController(text: fetchedColumns[i].columnName);
        _columnControllers.add(controller);
        _isColumnScan.add(fetchedColumns[i].isScannable);
        _isColumnUnique.add(fetchedColumns[i].isUnique);
        // BOC: To get the new columns data by Archit on 19-12-2025
        _calculationRules.add(fetchedColumns[i].calculationRule);
        _calculationDeps.add(fetchedColumns[i].calculationDepColumn);
        // EOC: To get the new columns data by Archit on 19-12-2025
        _columnTypes.add(fetchedColumns[i].columnType);
        FocusNode focusNode = FocusNode();
        _columnFocusNodes.add(focusNode);
        if (fetchedColumns[i].columnType == kInventoryColumnTypes[4] || fetchedColumns[i].columnType == kInventoryColumnTypes[5]) {
          List<InventorySheetColumnType> columnValues = await TableInventorySheetsColumnType.fetchAllValuesOfColumnByID(db, fetchedColumns[i].id);
          List<String> values = [];
          for (InventorySheetColumnType columnValue in columnValues) {
            values.add(columnValue.columnValue);
          }
          _columnValues.add(values);
        } else {
          _columnValues.add([]);
        }
      }
      setState(() {
        _sheetNameController.text = widget.sheetName;
      });
    }
    else{
      setState(() {
        _columnControllers.add(TextEditingController());
        _isColumnScan.add(false);
        _isColumnUnique.add(false);
        _columnTypes.add('Text');
        _columnValues.add([]);
        FocusNode focusNode = FocusNode();
        _columnFocusNodes.add(focusNode);
      });
    }
  }

  /// EOC Fetching the data from the database.

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        final result = await showConfirmationDialog(
            context,
            widget.sheetId == -1
                ? 'No new sheet will be added. Still want to go back?'
                : 'The changes done may not be saved. Still want to go back?');
        if (result == null || result == true) {
          Navigator.of(context).pop();
          return Future.value(true);
        } else
          return Future.value(false);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.sheetName.isNotEmpty ? 'Edit Sheet' : 'Create New Sheet',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              if (widget.sheetName.isNotEmpty)
                Text(
                  widget.sheetName,
                  style: TextStyle(fontSize: 12.0, color: Colors.white70),
                )
            ],
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.done, color: Colors.white),
              onPressed: _makingEntryOfSheetInTheDatabaseWithColumns,
              tooltip: 'Save Sheet',
            ),
          ],
        ),
        body: Container(
          decoration: BoxDecoration(
            color: Colors.grey[50],
          ),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSheetNameSection(),
                        SizedBox(height: 16),
                        _buildColumnsSection(),
                        SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
              // Save Changes button at the bottom
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: ElevatedButton.icon(
                  onPressed: _makingEntryOfSheetInTheDatabaseWithColumns,
                  icon: Icon(Icons.save),
                  label: Text(widget.sheetId == -1 ? 'Create Sheet' : 'Save Changes'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    minimumSize: Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _addColumn,
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          child: Icon(Icons.add),
          tooltip: 'Add Column',
        ),
      ),
    );
  }

  Widget _buildSheetNameSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sheet Information',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _sheetNameController,
              decoration: InputDecoration(
                labelText: 'Sheet Name',
                hintText: 'Enter a name for your sheet',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: Icon(Icons.description),
                filled: true,
                fillColor: Colors.white,
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a sheet name';
                }
                // Check if the value contains any invalid characters
                final invalidCharacters = RegExp(r'[\/:*?"<>|]');
                if (invalidCharacters.hasMatch(value)) {
                  return 'Sheet Name contains invalid characters';
                }
                return null;
              },
            ),
            if (widget.sheetId != -1) ...[
              SizedBox(height: 8),
              Text(
                'Sheet ID: ${widget.sheetId}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildColumnsSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Sheet Columns',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                Text(
                  '${_columnControllers.length} columns',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            // Column header row
            Container(
              padding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 30,
                    child: Tooltip(
                      message: 'Scannable',
                      child: Icon(
                        Icons.qr_code_scanner_sharp,
                        size: 18,
                        color: Colors.green[800],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 30,
                    child: Tooltip(
                      message: 'Unique',
                      child: Icon(
                        Icons.fingerprint,
                        size: 18,
                        color: Colors.green[800],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 6,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 5.0, right: 5.0),
                      child: Text(
                        'Column Name',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green[800],
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Text(
                      'Column Type',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green[800],
                        fontSize: 14,
                      ),
                    ),
                  ),
                  SizedBox(width: 30),
                ],
              ),
            ),
            SizedBox(height: 8),
            // Column items
            _columnControllers.isNotEmpty
                ? Column(
                    children: _columnControllers.map((controller) {
                      int index = _columnControllers.indexOf(controller);
                      return Card(
                        margin: EdgeInsets.only(bottom: 8),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 30,
                                // BOC: Use named constants - Fix for GitHub Issue #16
                                child: _columnTypes[index] == kInventoryColumnTypes[kDropdownColumnTypeIndex] || _columnTypes[index] == kInventoryColumnTypes[kRadioButtonsColumnTypeIndex] || _columnTypes[index] == kInventoryColumnTypes[kCalculatedColumnTypeIndex]
                                    ? Container()
                                    : Checkbox(
                                        value: _isColumnScan[index],
                                        activeColor: Colors.green,
                                        onChanged: (value) async {
                                          if(value == true && await LocalSharedPreference().getShowScannerMessage()) {
                                          await showScannerInfoDialog(context);
                                          }
                                          setState(() {
                                            _isColumnScan[index] = !_isColumnScan[index];
                                          });
                                        }),
                                // EOC: Use named constants
                              ),
                              SizedBox(
                                width: 30,
                                // BOC: Use named constants - Fix for GitHub Issue #16
                                child: _columnTypes[index] == kInventoryColumnTypes[kDropdownColumnTypeIndex] || _columnTypes[index] == kInventoryColumnTypes[kRadioButtonsColumnTypeIndex] || _columnTypes[index] == kInventoryColumnTypes[kCalculatedColumnTypeIndex]
                                    ? Container()
                                    : Checkbox(
                                // EOC: Use named constants
                                        value: _isColumnUnique[index],
                                        activeColor: Colors.green,
                                        onChanged: (value) async {
                                          if(value == true && await LocalSharedPreference().getShowUniqueMessage()) {
                                          await showUniqueInfoDialog(context);
                                          }
                                          setState(() {
                                            _isColumnUnique[index] = !_isColumnUnique[index];
                                          });
                                        }),
                              ),
                              Expanded(
                                flex: 6,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 5.0, right: 5.0),
                                  child: TextFormField(
                                    style: TextStyle(color: Colors.black, fontSize: 14.0),
                                    decoration: InputDecoration(
                                      hintText: 'Column Name',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                      filled: true,
                                      fillColor: Colors.white,
                                      isDense: true,
                                    ),
                                    controller: controller,
                                    focusNode: _columnFocusNodes[index],
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Required';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 4,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 5.0, right: 5.0),
                                  child: DropdownButtonFormField(
                                    isExpanded: true,
                                    style: TextStyle(color: Colors.black, fontSize: 14.0),
                                    decoration: InputDecoration(
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                      filled: true,
                                      fillColor: Colors.white,
                                      isDense: true,
                                    ),
                                    value: _columnTypes[index],
                                    items: kInventoryColumnTypes.map((type) {
                                      return DropdownMenuItem(
                                        child: Text(type),
                                        value: type,
                                      );
                                    }).toList(),
                                    onChanged: (value) async {
                                      // BOC: Use named constants instead of magic numbers - Fix for GitHub Issue #16
                                      if (value != null && value.toString() == kInventoryColumnTypes[kDropdownColumnTypeIndex] ||
                                          value.toString() == kInventoryColumnTypes[kRadioButtonsColumnTypeIndex]) {
                                        // Show a dialog to enter the value for the radio button or dropdown
                                        await showColumnValuesDialog(context, index);
                                      }
                                      // Calculated column setup
                                      if (value.toString() ==
                                          kInventoryColumnTypes[kCalculatedColumnTypeIndex]) {
                                        // BOC: Subscription enforcement - Fix for GitHub Issue #7
                                        // Check if user has purchased calculated field feature
                                        final billingProvider = Provider.of<InAppBillingProvider>(context, listen: false);
                                        if (!billingProvider.isCalculatedFieldAllowed) {
                                          final shouldPurchase = await showConfirmationDialog(
                                            context,
                                            'Calculated Field is a premium feature. Would you like to purchase it?',
                                          );
                                          if (shouldPurchase == true) {
                                            Navigator.pushNamed(context, 'store');
                                          }
                                          return; // Don't allow selecting calculated field without purchase
                                        }
                                        // EOC: Subscription enforcement

                                        // allow only one calculated column
                                        bool hasOtherCalculated = _columnTypes
                                            .asMap()
                                            .entries
                                            .any((entry) =>
                                        entry.key != index &&
                                            entry.value ==
                                                kInventoryColumnTypes[kCalculatedColumnTypeIndex]);
                                        if (hasOtherCalculated) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(SnackBar(
                                            content: Text(
                                                'Only one Calculated field is allowed.'),
                                          ));
                                          return;
                                        }
                                        await showCalculatedValuesDialog(
                                            context, index);
                                      }
                                      // EOC: Use named constants
                                      setState(() {
                                        _columnTypes[index] = value.toString();
                                      });
                                      if (_columnTypes[index] != value.toString() &&
                                          value.toString() != kInventoryColumnTypes[4] &&
                                          value.toString() != kInventoryColumnTypes[5]) {
                                        setState(() {
                                          _columnValues[index].clear();
                                        });
                                      }
                                      if (_columnValues[index].isEmpty &&
                                          (_columnTypes[index] == kInventoryColumnTypes[4] ||
                                              _columnTypes[index] == kInventoryColumnTypes[5])) {
                                        setState(() {
                                          _columnTypes[index] = 'Text';
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 30,
                                child: IconButton(
                                  icon: Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                    size: 20,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: BoxConstraints(),
                                  onPressed: () {
                                    _onRemove(controller);
                                  },
                                  tooltip: 'Remove Column',
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  )
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        'No columns added yet. Add your first column using the + button below.',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                          fontStyle: FontStyle.italic,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddColumnSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add More Columns',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
            SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _addColumn,
              icon: Icon(Icons.add),
              label: Text('Add Column'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _makingEntryOfSheetInTheDatabaseWithColumns,
              icon: Icon(Icons.save),
              label: Text(widget.sheetId == -1 ? 'Create Sheet' : 'Save Changes'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// BOC: Adding a new column to the sheet.
  /// PURPOSE: To add a new column to the sheet.
  /// BY: Anurag Chauhan ON 22-04-2024
  /// TASK ID: 148845
  void _addColumn() {
    setState(() {
      TextEditingController newController = TextEditingController();
      _columnControllers.add(newController);
      _isColumnScan.add(false);
      _isColumnUnique.add(false);
      _columnTypes.add('Text');
      _columnValues.add([]);
      // BOC: To add new column into the sheet by Archit on 19-12-2025
      _calculationRules.add(0);
      _calculationDeps.add(0);
      // EOC: To add new column into the sheet by Archit on 19-12-2025
      FocusNode newFocusNode = FocusNode();
      _columnFocusNodes.add(newFocusNode);
      newFocusNode.requestFocus();
    });
  }

  /// EOC Adding a new column to the sheet.

  /// BOC: Removing the column from the sheet.
  /// PURPOSE: To remove the column from the sheet.
  /// BY: Anurag Chauhan ON 22-04-2024
  /// @param controller: The controller of the column to be removed.
  /// TASK ID: 148845
  void _onRemove(TextEditingController controller) async {
    int index = _columnControllers.indexOf(controller);

    // BOC: Check if this column is a dependency for a calculated field - Fix for GitHub Issue #10
    // Prevent deletion of columns that calculated fields depend on
    if (index < fetchedColumns.length) {
      String columnIdToDelete = fetchedColumns[index].id;

      // Check if any calculated field depends on this column
      for (int i = 0; i < fetchedColumns.length; i++) {
        if (i != index && fetchedColumns[i].calculationDepColumn.toString() == columnIdToDelete) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Cannot delete: "${fetchedColumns[i].columnName}" (Calculated field) depends on this column.'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 4),
            ),
          );
          return; // Don't allow deletion
        }
      }
    }
    // EOC: Check calculated field dependency

    if (widget.sheetId != -1) {
      if (index > fetchedColumns.length) {
        setState(() {
          _columnControllers.remove(controller);
          _columnFocusNodes.removeAt(index);
          _isColumnUnique.removeAt(index);
          _isColumnScan.removeAt(index);
          _columnTypes.removeAt(index);
          _columnValues.removeAt(index);
        });
        return;
      }
      bool? result = await showConfirmationDialog(context, 'Do you really want to remove this column and its data?');
      if (result != null && result == true) {
        Database db = (await databaseHelper.database)!;
        if(index < fetchedColumns.length) {
          await TableInventorySheetsColumns.deleteAllRecordsOfColumnIdWithSheetId(db, fetchedColumns[index].id, widget.sheetId.toString());
          await TableInventorySheetsColumnType.deleteAllRecordsOfColumnID(db, fetchedColumns[index].id);
          await DynamicInventoryTables.dropColumn(db, widget.sheetId.toString(), fetchedColumns[index].id);
        }
        setState(() {
          _columnControllers.remove(controller);
          _columnFocusNodes.removeAt(index);
          _isColumnUnique.removeAt(index);
          _isColumnScan.removeAt(index);
          _columnTypes.removeAt(index);
          _columnValues.removeAt(index);
          if(index < fetchedColumns.length)
          fetchedColumns.removeAt(index);
        });
      }
    } else {
      setState(() {
        _columnControllers.remove(controller);
        _columnFocusNodes.removeAt(index);
        _isColumnUnique.removeAt(index);
        _isColumnScan.removeAt(index);
        _columnTypes.removeAt(index);
        _columnValues.removeAt(index);
      });
    }
  }

  /// EOC Removing the column from the sheet.

  /// BOC: Helper to convert stored index to actual column ID for calculated field dependency
  /// Code Review Fix on 28-12-2025
  /// Updated: Fix for GitHub Issue #12 - Added safe parsing with error handling
  int _getCalculationDepColumnId(int columnIndex) {
    // If no calculation dependency stored or column index out of range, keep existing value
    if (_calculationDeps.length <= columnIndex || _calculationDeps[columnIndex] == 0) {
      if (columnIndex < fetchedColumns.length) {
        return fetchedColumns[columnIndex].calculationDepColumn;
      }
      return 0;
    }

    int storedIndex = _calculationDeps[columnIndex];

    // Convert the stored index to actual column ID from existing columns
    if (storedIndex >= 0 && storedIndex < fetchedColumns.length) {
      // BOC: Safe parsing - Fix for GitHub Issue #12
      int? parsedId = int.tryParse(fetchedColumns[storedIndex].id);
      if (parsedId == null) {
        debugPrint('Warning: Invalid column ID "${fetchedColumns[storedIndex].id}" for calculated field dependency');
        return 0;
      }
      return parsedId;
      // EOC: Safe parsing
    }

    // Index out of range - return 0 as fallback
    debugPrint('Warning: Calculated field dependency index $storedIndex out of range (max: ${fetchedColumns.length - 1})');
    return 0;
  }
  /// EOC: Helper to convert stored index to actual column ID

  /// BOC: Making Entry of Sheet in the Database with Columns.
  /// PURPOSE: To insert or update the sheet in the database with the columns.
  /// BY: Anurag Chauhan ON 22-04-2024
  /// TASK ID: 148845
  /// TODO : Correct this code to correct Dropdown and Radio Buttons Column Editing.
  Future<void> _makingEntryOfSheetInTheDatabaseWithColumns() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    DatabaseHelper databaseHelper = DatabaseHelper();
    Database db = (await databaseHelper.database)!;
    if (widget.sheetId == -1) {
      bool isSheetNameExists = await TableInventorySheets.checkSheetExistWithSameName(db, _sheetNameController.text.trim());
      if (isSheetNameExists) {
        await showSheetAlreadyExistsDialog(context);
        return;
      }
    }
    String createdDateTime = getCurrentDateTime();

    // Inserting the sheet in the database with columns
    if (widget.sheetId == -1) {
      HashMap<int, List<InventorySheetColumnType>?> hashMap = HashMap();
      List<InventorySheetColumn> columnNamesList = [];
      for (int i = 0; i < _columnControllers.length; i++) {
        InventorySheetColumn column = InventorySheetColumn(
          id: i.toString(),
          columnName: _columnControllers[i].text.trim(),
          columnType: _columnTypes[i],
          isScannable: _isColumnScan[i],
          isUnique: _isColumnUnique[i],
          //BOC: New columns to be inserted into the sheet By Archit on 19-12-2025
          calculationRule: _calculationRules.length > i ? _calculationRules[i] : 0,
          calculationDepColumn: _calculationDeps.length > i ? _calculationDeps[i] : 0,
          calculationFrequencyColumn: 0,
          //EOC: New columns to be inserted into the sheet By Archit on 19-12-2025
        );
        columnNamesList.add(column);

        if (_columnTypes[i] == kInventoryColumnTypes[4] || _columnTypes[i] == kInventoryColumnTypes[5]) {
          List<InventorySheetColumnType>? colValues = [];
          for (int j = 0; j < _columnValues[i].length; j++) {
            InventorySheetColumnType columnType = InventorySheetColumnType(
              id: '',
              columnId: '',
              columnValue: _columnValues[i][j],
              isDefault: true,
              createdDate: getCurrentDateTime(),
              modifiedDate: getCurrentDateTime(),
              updateFlag: '0',
            );
            colValues.add(columnType);
          }
          hashMap[i] = colValues;
        } else {
          hashMap[i] = null;
        }
      }
      await TableInventorySheets.insertNewSheet(db, _sheetNameController.text.trim(), createdDateTime, null);
      int sheetId = await TableInventorySheets.getLastInsertedId(db);
      List<int> columnIds = await TableInventorySheetsColumns.insertColumns(db, sheetId.toString(), columnNamesList, hashMap, createdDateTime);
      await DynamicInventoryTables.createTable(db, sheetId.toString(), columnIds);

      // BOC: Convert stored index to actual column ID for calculated field dependency
      // Code Review Fix on 28-12-2025: For new sheets, _calculationDeps stores an index
      // that needs to be converted to the actual column ID after insertion
      //
      // NOTE (GitHub Issue #8): This is a two-step operation (insert then update) which
      // creates a brief window where the database has invalid data. While not ideal,
      // this is acceptable because:
      // 1. SQLite operations on the same connection are sequential (no concurrent writes)
      // 2. The app doesn't read this data until sheet editing is complete
      // 3. A proper fix would require refactoring insertColumns to accept resolved dependencies
      //
      // Future improvement: Pass the resolved column IDs directly to insertColumns
      for (int i = 0; i < _calculationRules.length; i++) {
        if (_calculationRules[i] != 0 && _calculationDeps.length > i) {
          int depIndex = _calculationDeps[i];
          // Validate index is within bounds and convert to actual column ID
          if (depIndex >= 0 && depIndex < columnIds.length) {
            int actualDepColumnId = columnIds[depIndex];
            await db.update(
              TableInventorySheetsColumns.tableName,
              {TableInventorySheetsColumns.calculation_dep_column: actualDepColumnId},
              where: '${TableInventorySheetsColumns.getId} = ?',
              whereArgs: [columnIds[i]],
            );
          }
        }
      }
      // EOC: Convert stored index to actual column ID
    }

    // Updating the sheet in the database with columns
    if (widget.sheetId != -1) {
      List<InventorySheetColumn> updatedColumns = [];
      List<InventorySheetColumn> addedColumns = [];
      List<int> addedColumnsIds = [];
      HashMap<int, List<InventorySheetColumnType>?> addedColumnTypes = HashMap();
      HashMap<int, List<InventorySheetColumnType>?> updatedColumnTypes = HashMap();

      if (widget.sheetName != _sheetNameController.text.trim())
        await TableInventorySheets.updateSheetName(db, widget.sheetId, _sheetNameController.text.trim(), createdDateTime);
      int diff = _columnControllers.length - fetchedColumns.length;
      for (int i = 0; i < fetchedColumns.length; i++) {
        if (fetchedColumns[i].columnName.trim() != _columnControllers[i].text.trim() ||
            fetchedColumns[i].isScannable != _isColumnScan[i] ||
            fetchedColumns[i].isUnique != _isColumnUnique[i] ||
            fetchedColumns[i].columnType != _columnTypes[i]) {
          InventorySheetColumn updatedColumn = InventorySheetColumn(
            id: fetchedColumns[i].id,
            columnName: _columnControllers[i].text.trim(),
            columnType: _columnTypes[i],
            isScannable: _isColumnScan[i],
            isUnique: _isColumnUnique[i],
            //BOC: To Update new columns By Archit on 19-12-2025
            // Code Review Fix on 28-12-2025: Convert stored index to column ID
            calculationRule: _calculationRules.length > i ? _calculationRules[i] : fetchedColumns[i].calculationRule,
            calculationDepColumn: _getCalculationDepColumnId(i),
            calculationFrequencyColumn: fetchedColumns[i].calculationFrequencyColumn,
            //EOC: To Update new columns By Archit on 19-12-2025
          );
          updatedColumns.add(updatedColumn);
        }

        if (_columnTypes[i] == fetchedColumns[i].columnType) {
          if (_columnTypes[i] == kInventoryColumnTypes[4] || _columnTypes[i] == kInventoryColumnTypes[5]) {
            List<InventorySheetColumnType> columnValues = await TableInventorySheetsColumnType.fetchAllValuesOfColumnByID(db, fetchedColumns[i].id);
            List<String> values = [];
            for (InventorySheetColumnType columnValue in columnValues) {
              values.add(columnValue.columnValue);
            }
            if (values != _columnValues[i]) {
              await TableInventorySheetsColumnType.deleteAllRecordsOfColumnID(db, fetchedColumns[i].id);
              List<InventorySheetColumnType> columnTypes = [];
              for (int j = 0; j < _columnValues[i].length; j++) {
                InventorySheetColumnType columnType = InventorySheetColumnType(
                  id: '',
                  columnId: '',
                  columnValue: _columnValues[i][j],
                  isDefault: true,
                  createdDate: getCurrentDateTime(),
                  modifiedDate: getCurrentDateTime(),
                  updateFlag: '0',
                );
                columnTypes.add(columnType);
              }
              updatedColumnTypes[i] = columnTypes;
            }
          }
        }

        if (_columnTypes[i] != fetchedColumns[i].columnType && _columnTypes[i] == kInventoryColumnTypes[4] || _columnTypes[i] == kInventoryColumnTypes[5]) {
          await TableInventorySheetsColumnType.deleteAllRecordsOfColumnID(db, fetchedColumns[i].id);
          List<InventorySheetColumnType> columnTypes = [];
          for (int j = 0; j < _columnValues[i].length; j++) {
            InventorySheetColumnType columnType = InventorySheetColumnType(
              id: '',
              columnId: '',
              columnValue: _columnValues[i][j],
              isDefault: true,
              createdDate: getCurrentDateTime(),
              modifiedDate: getCurrentDateTime(),
              updateFlag: '0',
            );
            columnTypes.add(columnType);
          }
          updatedColumnTypes[i] = columnTypes;
        }
        else{
          updatedColumnTypes[i] = null;
        }
      }
      if (diff > 0) {
        for (int i = _columnControllers.length - diff; i < _columnControllers.length; i++) {
          InventorySheetColumn addedColumn = InventorySheetColumn(
            id: '',
            columnName: _columnControllers[i].text.trim(),
            columnType: _columnTypes[i],
            isScannable: _isColumnScan[i],
            isUnique: _isColumnUnique[i],
            // BOC: Adding new columns By Archit on 19-12-2025
            calculationRule: _calculationRules.length > i ? _calculationRules[i] : 0,
            calculationDepColumn: _calculationDeps.length > i ? _calculationDeps[i] : 0,
            calculationFrequencyColumn: 0,
            // EOC: Adding new columns By Archit on 19-12-2025
          );
          addedColumns.add(addedColumn);
          if (_columnTypes[i] == kInventoryColumnTypes[4] || _columnTypes[i] == kInventoryColumnTypes[5]) {
            List<InventorySheetColumnType> columnValues = [];
            for (int j = 0; j < _columnValues[i].length; j++) {
              InventorySheetColumnType columnType = InventorySheetColumnType(
                id: '',
                columnId: '',
                columnValue: _columnValues[i][j],
                isDefault: true,
                createdDate: getCurrentDateTime(),
                modifiedDate: getCurrentDateTime(),
                updateFlag: '0',
              );
              columnValues.add(columnType);
            }
            addedColumnTypes[i] = columnValues;
          }
          else{
            addedColumnTypes[i] = null;
          }
        }
        addedColumnsIds =
            await TableInventorySheetsColumns.insertColumns(db, widget.sheetId.toString(), addedColumns, addedColumnTypes, createdDateTime);
      }
      if (updatedColumns.isNotEmpty) await TableInventorySheetsColumns.updateColumns(db, widget.sheetId.toString(), updatedColumns, updatedColumnTypes, createdDateTime);
      for (int columnId in addedColumnsIds) await DynamicInventoryTables.addNewColumn(db, widget.sheetId.toString(), columnId);
    }

    //Show success dialog
    showSheetCreatedDialog(context, _sheetNameController.text, widget.sheetId.toString());

    /// EOC Making Entry of Sheet in the Database with Columns.
  }


  /// BOC: Show Column Values Dialog.
  /// PURPOSE: To show the dialog to add the values of the radio button or dropdown.
  /// BY: Anurag Chauhan ON 22-04-2024
  /// TASK ID: 148845
  showColumnValuesDialog(BuildContext context, int index) async {
    List<String> columnValue = _columnValues[index];
    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            final _formKey = GlobalKey<FormState>();
            return WillPopScope(
              onWillPop: () async {
                Navigator.of(context).pop();
                return Future.value(true);
              },
              child: AlertDialog(
                title: Text(
                  'Add Options',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                content: Form(
                  key: _formKey,
                  child: Container(
                    width: double.maxFinite,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Add values for ${_columnTypes[index]} options',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[700],
                            ),
                          ),
                          SizedBox(height: 16),
                          if (columnValue.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                'No options added yet. Add your first option below.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ...columnValue.map((value) {
                            int valueIndex = columnValue.indexOf(value);
                            return Card(
                              margin: EdgeInsets.only(bottom: 8),
                              elevation: 1,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 8,
                                      child: TextFormField(
                                        decoration: InputDecoration(
                                          hintText: 'Option value',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                          filled: true,
                                          fillColor: Colors.white,
                                          isDense: true,
                                        ),
                                        initialValue: value,
                                        onChanged: (newValue) {
                                          columnValue[valueIndex] = newValue;
                                        },
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Required';
                                          }
                                          return null;
                                        },
                                        textInputAction: TextInputAction.next,
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                        size: 20,
                                      ),
                                      padding: EdgeInsets.zero,
                                      constraints: BoxConstraints(),
                                      onPressed: () {
                                        setState(() {
                                          columnValue.removeAt(valueIndex);
                                        });
                                      },
                                      tooltip: 'Remove Option',
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child: Text('Cancel', style: TextStyle(color: Colors.grey[700])),
                  ),
                  TextButton(
                    onPressed: () {
                      if (!_formKey.currentState!.validate()) {
                        return;
                      }
                      _formKey.currentState!.save();
                      setState(() {
                        columnValue.add('');
                      });
                    },
                    child: Text('Add Option', style: TextStyle(color: Colors.green)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (!_formKey.currentState!.validate()) {
                        return;
                      }
                      _formKey.currentState!.save();
                      _columnValues[index] = columnValue;
                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: Text('Save'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// BOC: Show Calculated Values Dialog.
  /// PURPOSE: To show the dialog to select the rules and dependent fields.
  /// BY: Archit ON 19-12-2025
  showCalculatedValuesDialog(BuildContext context, int index) async {
    final List<int> scannableUniqueIndexes = [];
    final List<int> ruleValues = List.generate(10, (i) => i + 1);

    // Filtering columns for dropdown to become a column on which calculated fields can depend upon
    for (int i = 0; i < _columnControllers.length; i++) {
      if (_isColumnScan[i] == true && _isColumnUnique[i] == true && i != index) {
        scannableUniqueIndexes.add(i);
      }
    }

    // if no valid depending column is found
    if (scannableUniqueIndexes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No Unique + Scannable columns available. Please mark a column as both Unique and Scannable first.'),
        ),
      );
      return;
    }

    // Get stored values if editing
    int storedRule = _calculationRules.length > index ? _calculationRules[index] : 0;
    String selectedRule = storedRule < 0 ? kCalculationRuleType[1] : kCalculationRuleType[0];
    int selectedRuleValue = storedRule == 0 ? 1 : storedRule.abs();
    int selectedScannableField = _calculationDeps.length > index && _calculationDeps[index] != 0
        ? _calculationDeps[index]
        : (scannableUniqueIndexes.isNotEmpty ? scannableUniqueIndexes.first : -1);
    final _formKey = GlobalKey<FormState>();
    String currentSelectedRule = selectedRule;
    int currentSelectedRuleValue = selectedRuleValue;
    int currentSelectedScannableField = selectedScannableField;
    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {


            return WillPopScope(
              onWillPop: () async {
                // Reset column type if cancelled
                setState(() {
                  _columnTypes[index] = 'Text';
                });
                Navigator.of(context).pop();
                return Future.value(true);
              },
              child: AlertDialog(
                title: Text(
                  'Add Calculation Rules',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                content: Form(
                  key: _formKey,
                  child: SizedBox(
                    width: double.maxFinite,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Warning about trial version
                          Container(
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.orange),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.info_outline, color: Colors.orange),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'This is a trial version of Calculated Field feature.',
                                    style: TextStyle(fontSize: 14, color: Colors.orange[900]),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 16),
                          // Purchase button
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).pop();
                              // Navigate to store/paywall
                              Navigator.pushNamed(context, 'store'); // Adjust route name as needed
                            },
                            icon: Icon(Icons.shopping_cart),
                            label: Text('Purchase now'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                            ),
                          ),
                          SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              Icon(
                                Icons.warning,
                                color: Colors.yellow,
                              ),
                              Expanded(
                                child: Text(
                                  'The dependent column must be Unique + Scannable. Only such columns are shown below.',
                                  style: TextStyle(fontSize: 14),
                                  softWrap: true,
                                  maxLines: null,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 16),
                          Container(
                            padding: EdgeInsets.symmetric(
                                vertical: 8, horizontal: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 6,
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                        left: 5.0, right: 5.0),
                                    child: Text(
                                      'Rule',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green[800],
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    'Value',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green[800],
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 30),
                              ],
                            ),
                          ),
                          SizedBox(height: 8),
                          Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            elevation: 1,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Column(
                                children: [
                                  DropdownButtonFormField<String>(
                                    value: currentSelectedRule,
                                    decoration: InputDecoration(
                                      labelText: 'Calculation Rule',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      isDense: true,
                                    ),
                                    items: kCalculationRuleType
                                        .map((rule) => DropdownMenuItem<String>(
                                        value: rule, child: Text(rule)))
                                        .toList(),
                                    onChanged: (value) {
                                      setState(() {
                                        currentSelectedRule = value!;
                                      });
                                    },
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Please select a rule';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                  DropdownButtonFormField<int>(
                                    value: currentSelectedRuleValue,
                                    decoration: InputDecoration(
                                      labelText: 'Rule Value',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      isDense: true,
                                    ),
                                    items: ruleValues
                                        .map((val) => DropdownMenuItem<int>(
                                        value: val, child: Text('$val')))
                                        .toList(),
                                    onChanged: (value) {
                                      setState(() {
                                        currentSelectedRuleValue = value ?? 1;
                                      });
                                    },
                                    validator: (value) {
                                      if (value == null) {
                                        return 'Please select a value';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                  DropdownButtonFormField<int>(
                                    decoration: InputDecoration(
                                      labelText: 'Dependent Column',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      isDense: true,
                                    ),
                                    value: currentSelectedScannableField != -1
                                        ? currentSelectedScannableField
                                        : null,
                                    hint: const Text('Select Scannable Field'),
                                    items: scannableUniqueIndexes.map((i) {
                                      return DropdownMenuItem<int>(
                                        value: i,
                                        child: Text(_columnControllers[i].text),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      print("value selected:: $value, fetched columns ${fetchedColumns[value ??0].columnName}");
                                      setState(() {
                                        if(value != -1 && value != null){
                                          currentSelectedScannableField = value;
                                        }
                                      });
                                    },
                                    validator: (value) {
                                      if (value == null || value == -1) {
                                        return 'Please select a dependent column';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      // Reset column type if cancelled
                      setState(() {
                        _columnTypes[index] = 'Text';
                      });
                      Navigator.of(context).pop();
                    },
                    child: Text('Cancel',
                        style: TextStyle(color: Colors.grey[700])),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (!_formKey.currentState!.validate()) {
                        return;
                      }
                      _formKey.currentState!.save();

                      // Calculate rule value (negative for decrease, positive for increase)
                      int ruleValue = currentSelectedRule == kCalculationRuleType[1]
                          ? -currentSelectedRuleValue
                          : currentSelectedRuleValue;

                      // Update state
                      setState(() {
                        if (_calculationRules.length <= index) {
                          // Extend lists if needed
                          while (_calculationRules.length <= index) {
                            _calculationRules.add(0);
                            _calculationDeps.add(0);
                          }
                        }
                        _calculationRules[index] = ruleValue;
                        // BOC: Code Review Fix on 28-12-2025
                        // Store the index temporarily - will be converted to column ID during save
                        // This fixes crash when creating new sheets where fetchedColumns is empty
                        _calculationDeps[index] = currentSelectedScannableField;
                        // EOC: Code Review Fix
                        // BOC: Removed dead code - Fix for GitHub Issue #13
                        // calculatedFieldValues map was never used anywhere
                        // EOC: Removed dead code
                      });
                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: Text('Save'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

}



/**
 * EOC
 */
