import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/model/standard/sheets.dart';
import 'package:barcodetosheet/provider/in_app_billing_provider.dart';
import 'package:barcodetosheet/screen/common/store.dart';
import 'package:barcodetosheet/screen/common/widgets.dart';
import 'package:barcodetosheet/screen/standard/add_or_edit_sheet.dart';
import 'package:barcodetosheet/screen/standard/data_entry_sheet.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../common/constants.dart';
import '../../database/database_helper.dart';
import '../../provider/sheets_list_provider.dart';

/// BOC : Sheets Grid Screen to Display List of Sheets Created by the User.
/// PURPOSE: This is used to Display the Listing of Sheets Created for different types of user.
/// BY: Anurag Chauhan ON 18-04-2024
/// TASK ID: 148845
class SheetsGridScreen extends StatefulWidget {
  static const route = 'sheets_grid_screen';

  const SheetsGridScreen({Key? key}) : super(key: key);

  @override
  _SheetsGridScreenState createState() => _SheetsGridScreenState();
}

class _SheetsGridScreenState extends State<SheetsGridScreen> {
  late SheetsListProvider _sheetsListProvider;

  @override
  void initState() {
    super.initState();
    _sheetsListProvider = Provider.of<SheetsListProvider>(context, listen: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _sheetsListProvider.sheetsList.length == 0
          ? null
          : PreferredSize(
            preferredSize: Size.fromHeight(50.0),
            child: AppBar(
              foregroundColor: Colors.black,
              backgroundColor: Colors.white,
                elevation: 0,
                title: Consumer<SheetsListProvider>(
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
          ),
      body: Consumer<SheetsListProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return showProgressIndicator('Loading Sheets...');
          } else {
            List<Sheets> sheets = provider.sheetsList;
            return sheets.isEmpty
                ? _buildEmptyState()
                : Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 1,
                        childAspectRatio: 4,
                        crossAxisSpacing: 0,
                        mainAxisSpacing: 0,
                      ),
                      itemCount: sheets.length,
                      itemBuilder: (context, index) {
                        return _buildTableGridItem(context, sheets[index]);
                      },
                    ),
                  );
          }
        },
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(left: 32.0),
        child: Consumer<InAppBillingProvider>(
          builder: (context, provider, child) {
            return Row(
              mainAxisAlignment: provider.isProPlusUser || provider.isProUser ? MainAxisAlignment.end : MainAxisAlignment.spaceBetween,
              children: [
                if (!(provider.isProPlusUser || provider.isProUser))
                  FloatingActionButton(
                    onPressed: () {
                      Navigator.of(context).pushNamed(Store.route);
                    },
                    tooltip: kRemoveAds,
                    backgroundColor: Colors.amber,
                    child: const Icon(Icons.remove_shopping_cart_rounded, color: Colors.white),
                    heroTag: 'remove_ads',
                  ),
                FloatingActionButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AddOrEditSheetScreen(sheetName: '', sheetId: -1),
                      ),
                    ).then((value) => _sheetsListProvider.fetchSheets());
                  },
                  tooltip: kAddSheet,
                  backgroundColor: Theme.of(context).primaryColor,
                  child: const Icon(Icons.add, color: Colors.white),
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
            Icons.description_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          SizedBox(height: 16),
          Text(
            'Welcome to Barcode to Sheet!',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Create your first sheet by tapping the + button',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddOrEditSheetScreen(sheetName: '', sheetId: -1),
                ),
              ).then((value) => _sheetsListProvider.fetchSheets());
            },
            icon: Icon(Icons.add),
            label: Text('Create Sheet'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableGridItem(BuildContext context, Sheets sheet) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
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
                        color: Theme.of(context).primaryColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      Database? db = await DatabaseHelper().database;
                      showSheetOptions(context, db!, sheet.sheetName, sheet.id.toString(), _editSheet, _deleteSheet, _onClick, kAppType1);
                    },
                    child: Container(
                      padding: EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.more_vert, size: 20),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(
                'Modified: ${sheet.modifiedDate}',
                style: TextStyle(
                  fontSize: 12.0,
                  color: Colors.grey[600],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onClick(BuildContext context, String id, String sheetName, {bool isPreview = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DataEntrySheet(
          sheetName: sheetName,
          sheetId: int.parse(id),
          isPreview: isPreview,
        ),
      ),
    );
  }

  void _editSheet(BuildContext context, String sheetName, String id) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddOrEditSheetScreen(
          sheetName: sheetName,
          sheetId: int.parse(id),
        ),
      ),
    ).then((value) async => await _sheetsListProvider.fetchSheets());
  }

  Future<void> _deleteSheet(BuildContext context, String sheetId, String sheetName) async {
    final result = await showConfirmationDialog(context, 'Are you sure you want to delete $sheetName?');
    if (result != null && result) {
      await _sheetsListProvider.deleteSheet(int.parse(sheetId));
    }
  }
}

/// EOC
