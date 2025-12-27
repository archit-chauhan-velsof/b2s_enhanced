import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/database/database_helper.dart';
import 'package:barcodetosheet/database/dynamic_tables.dart';
import 'package:barcodetosheet/database/table_sheet_columns.dart';
import 'package:barcodetosheet/database/table_sheets.dart';
import 'package:barcodetosheet/model/standard/sheet_columns.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

/// BOC: Add or Edit Screen for Standard Users.
/// PURPOSE: It is used for Creating or Edit Sheets with Column Names.
/// BY: Anurag Chauhan On 19-04-2024
/// TASK ID: 148845

class AddOrEditSheetScreen extends StatefulWidget {
  static const route = 'add_or_edit_sheet';
  final String sheetName;
  final int sheetId;

  const AddOrEditSheetScreen({Key? key, required this.sheetName, required this.sheetId}) : super(key: key);

  @override
  _AddOrEditSheetScreenState createState() => _AddOrEditSheetScreenState();
}

class _AddOrEditSheetScreenState extends State<AddOrEditSheetScreen> {
  TextEditingController _sheetNameController = TextEditingController();
  TextEditingController _columnNameController = TextEditingController();
  List<TextEditingController> _columnControllers = [];
  List<FocusNode> _columnFocusNodes = [];
  List<SheetColumns> fetchedColumns = [];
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
      fetchedColumns = await TableSheetColumns.fetchAllSheetColumnsOfSheet(db, widget.sheetId.toString());
      for (int i = 1; i < fetchedColumns.length; i++) {
        final controller = TextEditingController(text: fetchedColumns[i].columnName);
        _columnControllers.add(controller);
        FocusNode focusNode = FocusNode();
        _columnFocusNodes.add(focusNode);
      }
      setState(() {
        _sheetNameController.text = widget.sheetName;
        if (fetchedColumns.isNotEmpty) _columnNameController.text = fetchedColumns[0].columnName;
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
          title: Column(
            children: [
              Text(widget.sheetName.isNotEmpty ? 'Edit Sheet' : 'Create New Sheet'),
              if (widget.sheetName.isNotEmpty)
                Text(
                  widget.sheetName,
                  style: TextStyle(fontSize: 10.0),
                )
            ],
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.done),
              onPressed: _makingEntryOfSheetInTheDatabaseWithColumns,
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.all(8.0),
                  decoration: BoxDecoration(border: Border.all(color: Colors.black12)),
                  child: Column(
                    children: [
                      Text('Required Fields'),
                      TextFormField(
                        controller: _sheetNameController,
                        decoration: InputDecoration(
                          labelText: 'Sheet Name*',
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Sheet Name is required';
                          }
                          // Check if the value contains any invalid characters
                          final invalidCharacters = RegExp(r'[\/:*?"<>|]');
                          if (invalidCharacters.hasMatch(value)) {
                            return 'Sheet Name contains invalid characters';
                          }
                          return null;
                        },
                      ),
                      TextFormField(
                        controller: _columnNameController,
                        decoration: InputDecoration(
                          labelText: 'Column Name*',
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Column Name is required';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16.0),
                Column(
                  children: _columnControllers.map((controller) {
                    return Container(
                      padding: EdgeInsets.all(8.0),
                      margin: EdgeInsets.only(bottom: 8.0),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black12),
                      ),
                      child: Column(
                        children: [
                          Align(
                            alignment: Alignment.topRight,
                            child: Container(
                              height: 25.0,
                              width: 25.0,
                              color: Colors.black54,
                              child: IconButton(
                                icon: Icon(
                                  Icons.close_outlined,
                                  color: Colors.white,
                                  size: 10.0,
                                ),
                                onPressed: () {
                                  _onRemove(controller);
                                },
                              ),
                            ),
                          ),
                          TextFormField(
                            controller: controller,
                            focusNode: _columnFocusNodes[_columnControllers.indexOf(controller)],
                            decoration: InputDecoration(
                              labelText: 'Column Name*',
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Column Name is required';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                SizedBox(height: 16.0),
                Text('Click + icon to add new columns'),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _addColumn,
          tooltip: 'Add Column',
          child: Icon(Icons.add),
          heroTag: 'add_column',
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
    int index = _columnControllers.indexOf(controller) + 1;
    if (widget.sheetId != -1) {
      if (index > fetchedColumns.length - 1) {
        setState(() {
          _columnControllers.remove(controller);
          _columnFocusNodes.removeAt(index-1);
        });
        return;
      }
      bool? result = await showConfirmationDialog(context, 'Do you really want to remove this column and its data?');
      if (result != null && result == true) {
        Database db = (await databaseHelper.database)!;
        await TableSheetColumns.deleteAllRecordsOfColumnIdWithSheetId(db, fetchedColumns[index].id, widget.sheetId.toString());
        await DynamicTables.dropColumn(db, widget.sheetId.toString(), fetchedColumns[index].id);
        setState(() {
          _columnControllers.remove(controller);
          _columnFocusNodes.removeAt(index - 1);
          fetchedColumns.removeAt(index);
        });
      }
    } else {
      setState(() {
        _columnControllers.remove(controller);
        _columnFocusNodes.removeAt(index-1);
      });
    }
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
    DatabaseHelper databaseHelper = DatabaseHelper();
    Database db = (await databaseHelper.database)!;

    if(widget.sheetId == -1){
      bool isSheetNameExists = await TableSheets.checkSheetExistWithSameName(db, _sheetNameController.text.trim());
      if(isSheetNameExists){
        await showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text('Sheet Name Already Exists'),
              content: Text('Sheet Name already exists. Please enter a different name.'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: Text('OK'),
                ),
              ],
            );
          },
        );
        return;
      }
    }

    String createdDateTime = getCurrentDateTime();
    _columnControllers.insert(0, _columnNameController);

    // Inserting the sheet in the database with columns
    if (widget.sheetId == -1) {
      await TableSheets.insertNewSheet(db, _sheetNameController.text, createdDateTime);
      int sheetID = await TableSheets.getLastInsertedId(db);
      List<int> columnIds = await TableSheetColumns.insertColumns(
          db, sheetID.toString(), _columnControllers.map((controller) => controller.text).toList(), createdDateTime);
      await DynamicTables.createTable(db, sheetID.toString(), columnIds, createdDateTime);
    }

    // Updating the sheet in the database with columns
    if (widget.sheetId != -1) {
      List<String> updatedColumns = [];
      List<String> updatedColumnsIds = [];
      List<String> addedColumns = [];
      List<int> addedColumnsIds = [];

      if (widget.sheetName != _sheetNameController.text.trim())
        await TableSheets.updateSheetName(db, widget.sheetId.toString(), _sheetNameController.text.trim(), createdDateTime);
      int diff = _columnControllers.length - fetchedColumns.length;
      for (int i = 0; i < fetchedColumns.length; i++) {
        if (fetchedColumns[i].columnName.trim() != _columnControllers[i].text.trim()) {
          updatedColumns.add(_columnControllers[i].text.trim());
          updatedColumnsIds.add(fetchedColumns[i].id);
        }
      }
      if (diff > 0) {
        for (int i = _columnControllers.length - diff; i < _columnControllers.length; i++) {
          addedColumns.add(_columnControllers[i].text.trim());
        }
        addedColumnsIds = await TableSheetColumns.insertColumns(db, widget.sheetId.toString(), addedColumns, createdDateTime);
      }
      if (updatedColumns.isNotEmpty)
        await TableSheetColumns.updateColumns(db, widget.sheetId.toString(), updatedColumns, updatedColumnsIds, createdDateTime);
      for (int columnId in addedColumnsIds) await DynamicTables.addNewColumn(db, widget.sheetId.toString(), columnId);
    }

    //Show success dialog
    showSheetCreatedDialog(context, _sheetNameController.text, widget.sheetId.toString());
  }
  /// EOC Making Entry of Sheet in the Database with Columns.
}

/**
 * EOC
 */
