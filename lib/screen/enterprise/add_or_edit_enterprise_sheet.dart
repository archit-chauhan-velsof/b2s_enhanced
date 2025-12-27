import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/common/constants.dart';
import 'package:barcodetosheet/helper/local_shared_preferences.dart';
import 'package:barcodetosheet/model/enterprise/enterprise_column_values.dart';
import 'package:barcodetosheet/model/enterprise/enterprise_columns.dart';
import 'package:barcodetosheet/model/enterprise/enterprise_sheets.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

/// BOC: Add or Edit Screen for Enterprise Sheets.
/// PURPOSE: It is used for Creating or Edit Sheets with Column Names.
/// BY: Anurag Chauhan On 19-04-2024
/// TASK ID: 148845
/// [sheetName] is the name of the sheet.
/// [sheetId] is the id of the sheet.
class AddOrEditEnterpriseSheetScreen extends StatefulWidget {
  static const route = 'add_or_edit_inventory_sheet';
  final String sheetName;
  final String sheetId;

  const AddOrEditEnterpriseSheetScreen({Key? key, required this.sheetName, required this.sheetId}) : super(key: key);

  @override
  _AddOrEditEnterpriseSheetScreenState createState() => _AddOrEditEnterpriseSheetScreenState();
}

class _AddOrEditEnterpriseSheetScreenState extends State<AddOrEditEnterpriseSheetScreen> {
  TextEditingController _sheetNameController = TextEditingController();
  List<TextEditingController> _columnControllers = [];
  List<bool> _isColumnScan = [];
  List<bool> _isColumnUnique = [];
  List<String> _columnTypes = [];
  List<FocusNode> _columnFocusNodes = [];
  List<EnterpriseSheetColumns> fetchedColumns = [];
  List<List<String>> _columnValues = []; // for Radio Button and Dropdown.
  final _formKey = GlobalKey<FormState>();
  int initialColumnCount = 0;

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
    if (widget.sheetId != '-1') {
      final sheetsFirebaseDatabase =
          FirebaseDatabase.instance.ref().child('sheet_columns').child(await LocalSharedPreference().getFirebaseEnterpriseId());
      fetchedColumns = EnterpriseSheetColumns.fromSnapshot(await sheetsFirebaseDatabase.child(widget.sheetId).get());
      initialColumnCount = fetchedColumns.length;
      for (EnterpriseSheetColumns column in fetchedColumns) {
        _columnControllers.add(TextEditingController(text: column.columnName));
        _isColumnScan.add(column.isScannable);
        _isColumnUnique.add(column.isUnique);
        _columnTypes.add(column.columnType);
        _columnValues.add(column.columnValues == null ? [] : column.columnValues!.map((e) => e.columnName).toList());
        _columnFocusNodes.add(FocusNode());
      }
      if(_columnControllers.length == 0) {
        _columnControllers.add(TextEditingController());
        _isColumnScan.add(false);
        _isColumnUnique.add(false);
        _columnTypes.add('Text');
        _columnValues.add([]);
        _columnFocusNodes.add(FocusNode());
      }
    }
    else{
      _columnControllers.add(TextEditingController());
      _isColumnScan.add(false);
      _isColumnUnique.add(false);
      _columnTypes.add('Text');
      _columnValues.add([]);
      _columnFocusNodes.add(FocusNode());
    }
    _sheetNameController.text = widget.sheetName;
    setState(() {});
  }
  /// EOC Fetching the data from the database.

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        final result = await showConfirmationDialog(
            context,
            widget.sheetId == '-1'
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
          backgroundColor: Theme.of(context).primaryColor,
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
                        SizedBox(height: 80), // Added extra padding at the bottom to avoid overlap
                      ],
                    ),
                  ),
                ),
              ),
              // Save Changes button at the bottom
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: Offset(0, -2),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: _makingEntryOfSheetInTheDatabaseWithColumns,
                  icon: Icon(Icons.save),
                  label: Text(widget.sheetId == '-1' ? 'Create Sheet' : 'Save Changes'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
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
        floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 80.0), // Move FAB up to avoid overlap
          child: FloatingActionButton(
            onPressed: _addColumn,
            backgroundColor: Theme.of(context).primaryColor,
            foregroundColor: Colors.white,
            child: Icon(Icons.add),
            tooltip: 'Add Column',
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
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
                color: Theme.of(context).primaryColor,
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
            if (widget.sheetId != '-1') ...[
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
                    color: Theme.of(context).primaryColor,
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
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 30,
                    child: Tooltip(
                      message: 'Scannable',
                      child: Icon(
                        Icons.qr_code_scanner_sharp,
                        size: 16,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 30,
                    child: Tooltip(
                      message: 'Unique',
                      child: Icon(
                        Icons.fingerprint,
                        size: 16,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ),
                                    Expanded(
                                      flex: 4,
                                      child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                        child: Text(
                        'Column Name',
                                          style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Theme.of(context).primaryColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                    flex: 3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                      child: Text(
                        'Type',
                                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Theme.of(context).primaryColor,
                        ),
                                        ),
                                      ),
                                    ),
                  SizedBox(width: 40),
                                  ],
                                ),
                              ),
            SizedBox(height: 8),
            // Column list
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: _columnControllers.length,
              itemBuilder: (context, index) {
                return _buildColumnItem(index);
              },
                              ),
                            ],
                          ),
      ),
    );
  }

  Widget _buildColumnItem(int index) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 4),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
            SizedBox(
              width: 30,
              child: Checkbox(
                                                  value: _isColumnScan[index],
                activeColor: Theme.of(context).primaryColor,
                visualDensity: VisualDensity.compact,
                onChanged: (value) {
                                                    setState(() {
                    _isColumnScan[index] = value!;
                  });
                },
              ),
            ),
            SizedBox(
              width: 30,
              child: Checkbox(
                                                  value: _isColumnUnique[index],
                activeColor: Theme.of(context).primaryColor,
                visualDensity: VisualDensity.compact,
                onChanged: (value) {
                                                    setState(() {
                    _isColumnUnique[index] = value!;
                                                    });
                },
              ),
                                        ),
                                              Expanded(
                                                flex: 4,
                                                child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                                  child: TextFormField(
                  controller: _columnControllers[index],
                  focusNode: _columnFocusNodes[index],
                                                    decoration: InputDecoration(
                    hintText: 'Column name',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide(width: 1),
                    ),
                  ),
                  style: TextStyle(fontSize: 13),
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
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: DropdownButtonFormField<String>(
                  value: _columnTypes[index],
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide(width: 1),
                    ),
                  ),
                  style: TextStyle(fontSize: 13),
                                                  isExpanded: true,
                  icon: Icon(Icons.arrow_drop_down, size: 20),
                  items: kInventoryColumnTypes.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(
                        value,
                        style: TextStyle(fontSize: 13, color: Colors.black),
                        selectionColor: Colors.black54,
                        overflow: TextOverflow.ellipsis,
                      ),
                                                    );
                                                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _columnTypes[index] = newValue!;
                      if (newValue == kInventoryColumnTypes[4] || newValue == kInventoryColumnTypes[5]) {
                        if (_columnValues[index].isEmpty) {
                          _columnValues[index] = ['Option 1'];
                        }
                      }
                    });
                                                  },
                                                ),
                                              ),
            ),
            Container(
              width: 40,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_columnTypes[index] == kInventoryColumnTypes[4] || _columnTypes[index] == kInventoryColumnTypes[5])
                    IconButton(
                      icon: Icon(
                        Icons.list,
                        color: Theme.of(context).primaryColor,
                        size: 18,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(),
                      onPressed: () {
                        showColumnValuesDialog(index);
                      },
                      tooltip: 'Edit options',
                    ),
                  IconButton(
                    icon: Icon(
                      Icons.delete,
                      color: Colors.red,
                      size: 18,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                    onPressed: () {
                      _removeColumn(index);
                    },
                    tooltip: 'Remove column',
                ),
              ],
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
  void _removeColumn(int index) async {
    setState(() {
      _columnControllers.removeAt(index);
      _columnFocusNodes.removeAt(index);
      _isColumnUnique.removeAt(index);
      _isColumnScan.removeAt(index);
      _columnTypes.removeAt(index);
      _columnValues.removeAt(index);
    });
  }

  /// EOC Removing the column from the sheet.

  /// BOC: Making Entry of Sheet in the Database with Columns.
  /// PURPOSE: To insert or update the sheet in the database with the columns.
  /// BY: Anurag Chauhan ON 22-04-2024
  /// TASK ID: 148845
  Future<void> _makingEntryOfSheetInTheDatabaseWithColumns() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    /// Check same name sheet already exists or not.
    final sheetsFirebaseDatabase =
          FirebaseDatabase.instance.ref().child('sheets').child(await LocalSharedPreference().getFirebaseEnterpriseId());
          DataSnapshot snapshot = await sheetsFirebaseDatabase.get();
      if (snapshot.value != null) {
        List<EnterpriseSheets> enterpriseSheets = EnterpriseSheets.fromSnapshot(snapshot);
        for (EnterpriseSheets sheet in enterpriseSheets) {
          if (sheet.sheetName == _sheetNameController.text && widget.sheetId == '-1') {
            showSnackBar(context, 'Sheet with the same name already exists.');
            return;
          }
        }
      }
    /// Check same name sheet already exists or not.

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              Padding(
                padding: EdgeInsets.only(left: 15),
                child: Text("Processing..."),
              ),
            ],
          ),
        );
      },
    );

    String enterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
    String enterpriseName = await LocalSharedPreference().getEnterpriseName();
    String userName = await LocalSharedPreference().getUserName();
    String userId = encodeEmail(await LocalSharedPreference().getEmailId());
    String currentDateTime = getCurrentDateTime();

    final sheetsDb = FirebaseDatabase.instance.ref().child('sheets').child(enterpriseId);
    final sheetId = widget.sheetId != '-1' ? widget.sheetId : sheetsDb.push().key;

    EnterpriseSheets enterpriseSheets = EnterpriseSheets(
      id: sheetId,
      sheetName: _sheetNameController.text,
      enterpriseName: enterpriseName,
      isLocked: false,
      lockedById: userId,
      lockedByUser: userName,
      modifiedDate: currentDateTime,
      ownerId: userId,
      ownerName: userName,
    );

    await sheetsDb.child(sheetId!).set(enterpriseSheets.toMap());

    List<EnterpriseSheetColumns> enterpriseSheetColumns = [];

    for (int i = 0; i < _columnControllers.length; i++) {
      String columnId;
      if (i > initialColumnCount - 1) {
        columnId = FirebaseDatabase.instance.ref().child('sheet_columns').child(enterpriseId).child(sheetId).push().key!;
      } else {
        columnId = fetchedColumns[i].id;
      }
      List<ColumnValues> columnValues = [];
      if (_columnTypes[i] == kInventoryColumnTypes[4] || _columnTypes[i] == kInventoryColumnTypes[5]) {
        for (int k = 0; k < _columnValues[i].length; k++) {
          ColumnValues columnValue = ColumnValues(
            columnId: '',
            columnName: _columnValues[i][k],
            isDefault: false,
            createdDate: getCurrentDateTime(),
            modifiedDate: getCurrentDateTime(),
          );
          columnValues.add(columnValue);
        }
      }
      EnterpriseSheetColumns enterpriseSheetColumn = EnterpriseSheetColumns(
        id: columnId,
        columnName: _columnControllers[i].text,
        columnType: _columnTypes[i],
        isScannable: _isColumnScan[i],
        isUnique: _isColumnUnique[i],
        sheetId: sheetId,
        createdDate: currentDateTime,
        modifiedDate: currentDateTime,
        isUniqueValidated: false,
        columnValues: columnValues,
      );
      enterpriseSheetColumns.add(enterpriseSheetColumn);
    }

    final columnsDb = FirebaseDatabase.instance.ref().child('sheet_columns').child(enterpriseId).child(sheetId);

    Map<String, Map<String, dynamic>> columnsBatch = {};
    for (EnterpriseSheetColumns enterpriseSheetColumn in enterpriseSheetColumns) {
      columnsBatch[enterpriseSheetColumn.id] = enterpriseSheetColumn.toMap();
    }
    await columnsDb.set(columnsBatch);

    Navigator.of(context).pop();

    showSheetCreatedDialog(context, _sheetNameController.text, sheetId.toString());
  }

  showColumnValuesDialog(int index) async {
    List<String> columnValue = [];
    columnValue = _columnValues[index];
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
                    color: Theme.of(context).primaryColor,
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
                    child: Text('Add Option', style: TextStyle(color: Theme.of(context).primaryColor)),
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
                      backgroundColor: Theme.of(context).primaryColor,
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
