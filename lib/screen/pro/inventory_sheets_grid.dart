import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/model/standard/sheets.dart';
import 'package:barcodetosheet/provider/in_app_billing_provider.dart';
import 'package:barcodetosheet/screen/common/store.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:sqflite/sqflite.dart';
import '../../common/constants.dart';
import '../../database/database_helper.dart';
import '../../database/dynamic_inventory_tables.dart';
import '../../database/table_inventory_sheets_columns.dart';
import '../../provider/inventory_sheets_list_provider.dart';
import '../common/widgets.dart';
import 'add_or_edit_inventory_sheet.dart';
import 'data_entry_sheet.dart';
import 'import_csv_excel.dart';

/// BOC : Sheets Grid Screen to Display List of Sheets Created by the User.
/// PURPOSE: This is used to Display the Listing of Sheets Created for different types of user.
/// BY: Anurag Chauhan ON 18-04-2024
/// TASK ID: 148845
class InventorySheetsGridScreen extends StatefulWidget {
  static const route = 'inventory_sheets_grid_screen';

  const InventorySheetsGridScreen({Key? key}) : super(key: key);

  @override
  _InventorySheetsGridScreenState createState() => _InventorySheetsGridScreenState();
}

class _InventorySheetsGridScreenState extends State<InventorySheetsGridScreen> {
  late InventorySheetsListProvider _inventorySheetsListProvider;

  @override
  void initState() {
    super.initState();
    _inventorySheetsListProvider = Provider.of<InventorySheetsListProvider>(context, listen: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.white,
        title: Consumer<InventorySheetsListProvider>(
          builder: (context, provider, child) {
            return Center(
                        child: Text(
                      'Total: ${provider.sheetsList.length} Sheets',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Theme.of(context).primaryColor,
                      ),
                    ));
                  },
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          color: Colors.grey[50],
        ),
        child: Consumer<InventorySheetsListProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return showProgressIndicator('Loading Sheets...');
            } else {
              List<Sheets> sheets = provider.sheetsList;
              return sheets.isEmpty
                  ? _buildEmptyState()
                  : GridView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: sheets.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16.0,
                        mainAxisSpacing: 16.0,
                        childAspectRatio: 1.2,
                      ),
                      itemBuilder: (context, index) {
                        return _buildTableListItem(context, sheets[index]);
                      },
                    );
            }
          },
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(left: 32.0),
        child: Consumer<InAppBillingProvider>(
          builder: (context, provider, child) {
            return Row(
              mainAxisAlignment: provider.isProUser || provider.isProPlusUser ? MainAxisAlignment.end : MainAxisAlignment.spaceBetween,
              children: [
                if (!(provider.isProUser || provider.isProPlusUser))
                  FloatingActionButton(
                    onPressed: () {
                      Navigator.pushNamed(context, Store.route);
                    },
                    tooltip: kRemoveAds,
                    backgroundColor: Colors.amber[700],
                    foregroundColor: Colors.white,
                    child: const Icon(Icons.remove_shopping_cart_rounded),
                    heroTag: 'remove_ads',
                  ),
                FloatingActionButton(
                  onPressed: () async {
                    if (!(provider.isProUser || provider.isProPlusUser) && _inventorySheetsListProvider.sheetsList.length >= 2) {
                      await showConfirmationDialog(context, 'You have reached the limit of 2 sheets. Please upgrade to Pro to create more sheets.',
                          onConfirm: () {
                        Navigator.of(context).pop(true);
                        Navigator.pushNamed(context, Store.route);
                      });
                      return;
                    }

                    await showDialog(
                      context: context,
                      builder: (context) {
                        return createNewSheetDialog(context);
                      },
                    ).then((value) async => await _inventorySheetsListProvider.fetchSheets());
                  },
                  tooltip: kAddSheet,
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  child: const Icon(Icons.add),
                  heroTag: 'add_sheet',
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          SizedBox(height: 16),
          Text(
            'Welcome to Barcode to Sheet!',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              'Create your first inventory sheet by tapping the + button below',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              _editSheet(context, '', '-1');
            },
            icon: Icon(Icons.add),
            label: Text('Create New Sheet'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// BOC: Method to handle the click event on the list item.
  /// PURPOSE: It will navigate to the Data Entry Screen.
  /// BY: Anurag Chauhan ON 18-04-2024
  /// TASK ID: 148845
  void _onClick(BuildContext context, String id, String sheetName, {bool isPreview = false}) async {
    DatabaseHelper databaseHelper = DatabaseHelper();
    Database? db = await databaseHelper.database;
    if(db !=null){
      bool hasCalculated = await TableInventorySheetsColumns.hasCalculatedField(db, id);
      // has calculated field but not in preview mode so, we need calculation details
      if (hasCalculated && !isPreview) {
        Map<String, dynamic>? calcInfo = await TableInventorySheetsColumns.getCalculatedFieldInfo(db, id);
        if (calcInfo != null) {
          String calcFieldName = calcInfo[TableInventorySheetsColumns
              .column_name] ?? 'Calculated Field';
          int ruleValue = (calcInfo[TableInventorySheetsColumns
              .calculation_rule] ?? 0).abs();

          // Check if sheet is empty
          List<List<String>> data = await DynamicInventoryTables.getAllRecords(
              db, id);
          bool isSheetEmpty = data.isEmpty;

          // Show mode selection dialog from "common_methods"
          String? selectedMode = await showCalculatedFieldModeDialog(
            context,
            calcFieldName,
            ruleValue,
            isSheetEmpty,
          );

          if (selectedMode == null) {
            // Nothing selected
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  InventoryDataEntrySheet(
                    sheetName: sheetName,
                    sheetId: int.parse(id),
                    isPreview: isPreview,
                    isScanningMode: selectedMode == 'scanning',
                  ),
            ),
          );
          return;
        }
      }
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => InventoryDataEntrySheet(
          sheetName: sheetName,
          sheetId: int.parse(id),
          isPreview: isPreview,
          isScanningMode:false,
        ),
      ),
    );
  }

  /// BOC: Method to Edit the Sheet.
  /// PURPOSE: It will navigate to the AddOrEditInventorySheetScreen.
  /// BY: Anurag Chauhan ON 18-04-2024
  /// TASK ID: 148845
  void _editSheet(BuildContext context, String sheetName, String id) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddOrEditInventorySheetScreen(
          sheetName: sheetName,
          sheetId: int.parse(id),
        ),
      ),
    ).then((value) async => await _inventorySheetsListProvider.fetchSheets());
  }

  /// BOC: Method to Delete the Sheet.
  /// PURPOSE: It will delete the sheet from the database.
  /// BY: Anurag Chauhan ON 18-04-2024
  /// TASK ID: 148845
  Future<void> _deleteSheet(BuildContext context, String sheetId, String sheetName) async {
    final result = await showConfirmationDialog(context, 'Are you sure you want to delete $sheetName?');
    if (result != null && result) {
      await _inventorySheetsListProvider.deleteSheet(int.parse(sheetId));
    }
  }

  /// BOC: Method to show the Menu Options on the AppBar.
  /// PURPOSE: It will show the options like Export, Edit, Delete, Preview.
  /// BY: Anurag Chauhan ON 18-04-2024
  /// TASK ID: 148845
  void showMenuOptionsOnAppbar(BuildContext context1, Database db, String sheetName, String sheetId) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: Icon(Icons.file_copy),
                title: Text('Export EXCEL'),
                onTap: () async {
                  try {
                    exportFile(db, context1, sheetName, sheetId, true, kAppType2, 'xlsx');
                  } catch (e, stackTrace) {
                    print('Error exporting XLSX file: $e');
                    print('Stack Trace: $stackTrace');
                    Sentry.captureException(e, stackTrace: stackTrace);
                  }
                  Navigator.pop(context, 'Export EXCEL');
                },
              ),
              ListTile(
                leading: Icon(Icons.file_copy_outlined),
                title: Text('Export CSV'),
                onTap: () {
                  try {
                    exportFile(db, context, sheetName, sheetId, true, kAppType2, 'csv');
                  } catch (e, stackTrace) {
                    print('Error exporting CSV file: $e');
                    Sentry.captureException(e, stackTrace: stackTrace);
                  }
                  Navigator.pop(context, 'Export CSV');
                },
              ),
              ListTile(
                leading: Icon(Icons.file_copy_outlined),
                title: Text('Export XML'),
                onTap: () {
                  try {
                    exportFile(db, context, sheetName, sheetId, true, kAppType2, 'xml');
                  } catch (e, stackTrace) {
                    print('Error exporting XML file: $e');
                    Sentry.captureException(e, stackTrace: stackTrace);
                  }
                  Navigator.pop(context, 'Export XML');
                },
              ),
              ListTile(
                leading: Icon(Icons.edit),
                title: Text('Edit'),
                onTap: () {
                  Navigator.pop(context, 'Edit');
                  _editSheet(context, sheetName, sheetId);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete),
                title: Text('Delete'),
                onTap: () {
                  Navigator.pop(context, 'Delete');
                  _deleteSheet(context, sheetId, sheetName);
                },
              ),
              ListTile(
                leading: Icon(Icons.preview),
                title: Text('Preview'),
                onTap: () {
                  Navigator.pop(context, 'Preview');
                  _onClick(context, sheetId, sheetName, isPreview: true);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  /// BOC: Method to Build the List Item.
  /// PURPOSE: It will build the list item for the GridView.
  /// BY: Anurag Chauhan ON 18-04-2024
  /// TASK ID: 148845
  Widget _buildTableListItem(BuildContext context, Sheets sheet) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          // print("============opening sheet xyz================");
          // bool? isScanningMode = await showDialog<bool>(
          //   context: context,
          //   builder: (BuildContext context) {
          //     return AlertDialog(
          //       title: const Text('File Opening Mode'),
          //       actions: <Widget>[
          //         TextButton(
          //           onPressed: () => Navigator.of(context).pop(false),
          //           child: const Text('Normal Data Entry'),
          //         ),
          //         TextButton(
          //           onPressed: () => Navigator.of(context).pop(true),
          //           child: const Text('Only Barcode Scanning'),
          //         ),
          //       ],
          //     );
          //   },
          // );
          // print("=======Scanning mode===== ::: $isScanningMode");
          _onClick(context, sheet.id.toString(), sheet.sheetName);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      sheet.sheetName,
                      style: TextStyle(
                        fontSize: 16.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[800],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.more_vert,
                      color: Colors.grey[700],
                    ),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                    onPressed: () async {
                      Database? db = await DatabaseHelper().database;
                      showSheetOptions(context, db!, sheet.sheetName, sheet.id.toString(), _editSheet, _deleteSheet, _onClick, kAppType2);
                    },
                  ),
                ],
              ),
              Divider(),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 14,
                    color: Colors.grey[600],
                  ),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      sheet.modifiedDate,
                      style: TextStyle(
                        fontSize: 12.0,
                        color: Colors.grey[600],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _actionButton(
                    icon: Icons.edit,
                    tooltip: 'Edit',
                    onTap: () => _editSheet(context, sheet.sheetName, sheet.id.toString()),
                  ),
                  SizedBox(width: 8),
                  _actionButton(
                    icon: Icons.visibility,
                    tooltip: 'Preview',
                    onTap: () => _onClick(context, sheet.id.toString(), sheet.sheetName, isPreview: true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Tooltip(
        message: tooltip,
        child: Container(
          padding: EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(
            icon,
            size: 18,
            color: Colors.green[700],
          ),
        ),
      ),
    );
  }

  /// BOC: Method to Create New Sheet Dialog.
  /// PURPOSE: It will show the dialog to create the new sheet.
  /// BY: Anurag Chauhan ON 18-04-2024
  /// TASK ID: 148845
  Widget createNewSheetDialog(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
      ),
      elevation: 8.0,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.0),
        ),
        padding: const EdgeInsets.all(0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16.0),
                  topRight: Radius.circular(16.0),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.grid_on,
                    size: 28,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Create New Sheet',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _editSheet(context, '', '-1');
                    },
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('Create New Sheet Manually'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => ImportExcelCSVFile())).then(
                        (value) => Navigator.pop(context),
                      );
                    },
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Import CSV/XLSX'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[200],
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                  // Commented buttons remain commented as in original code
                  // const SizedBox(height: 16),
                  // ElevatedButton.icon(
                  //   onPressed: () {
                  //     // Action for creating from templates
                  //   },
                  //   icon: const Icon(Icons.template_outlined),
                  //   label: const Text('Create from Templates'),
                  //   style: ElevatedButton.styleFrom(
                  //     backgroundColor: Colors.grey[200],
                  //     foregroundColor: Colors.black87,
                  //     padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  //     shape: RoundedRectangleBorder(
                  //       borderRadius: BorderRadius.circular(8),
                  //     ),
                  //     minimumSize: const Size(double.infinity, 48),
                  //   ),
                  // ),
                  // const SizedBox(height: 16),
                  // ElevatedButton.icon(
                  //   onPressed: () {
                  //     // Action for importing from Google Sheets
                  //   },
                  //   icon: const Icon(Icons.cloud_download),
                  //   label: const Text('Import from Google Sheets'),
                  //   style: ElevatedButton.styleFrom(
                  //     backgroundColor: Colors.grey[200],
                  //     foregroundColor: Colors.black87,
                  //     padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  //     shape: RoundedRectangleBorder(
                  //       borderRadius: BorderRadius.circular(8),
                  //     ),
                  //     minimumSize: const Size(double.infinity, 48),
                  //   ),
                  // ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// EOC
