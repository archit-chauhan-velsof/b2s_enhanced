import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/helper/local_shared_preferences.dart';
import 'package:barcodetosheet/helper/subscription_helper.dart';
import 'package:barcodetosheet/model/enterprise/enterprise_sheets.dart';
import 'package:barcodetosheet/provider/in_app_billing_provider.dart';
import 'package:barcodetosheet/screen/enterprise/add_or_edit_enterprise_sheet.dart';
import 'package:barcodetosheet/screen/enterprise/data_entry_enterprise_sheet.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../common/constants.dart';
import '../../database/database_helper.dart';
import '../../model/enterprise/user.dart';
import '../../provider/enterprise_sheets_list_provider.dart';
import '../common/widgets.dart';
import '../home/home_screen.dart';
import '../pro/import_csv_excel.dart';

/// BOC: Sheets Grid Screen to Display List of Sheets Created by the User.
/// PURPOSE: This is used to Display the Listing of Sheets Created for different types of user.
/// BY: Anurag Chauhan ON 18-04-2024
/// TASK ID: 148845
class EnterpriseSheetsGridScreen extends StatefulWidget {
  static const route = 'enterprise_sheets_grid_screen';

  const EnterpriseSheetsGridScreen({Key? key}) : super(key: key);

  @override
  _EnterpriseSheetsGridScreenState createState() => _EnterpriseSheetsGridScreenState();
}

class _EnterpriseSheetsGridScreenState extends State<EnterpriseSheetsGridScreen> {
  late EnterpriseSheetsListProvider _enterpriseSheetsListProvider;
  bool _isLoading = false;
  String uniqueId = "";
  late List<Widget> usersWidget;

  @override
  void initState() {
    super.initState();
    _enterpriseSheetsListProvider = Provider.of<EnterpriseSheetsListProvider>(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
      getSubStatus();
    });
  }

  Future<void> getSubStatus() async {
    setState(() {
      _isLoading = true;
    });
    final status = await SubscriptionService().checkSubscription();
    final userType = await LocalSharedPreference().getUserType();
    uniqueId = await LocalSharedPreference().getEnterpriseUniqueId();
    print('Subscription Status: $status');
    print('User Type: $userType');
    if (!status && userType.toLowerCase() == 'admin') {
      setState(() {
        _isLoading = false;
      });
      /// show dialog to renew the subscription
      if (await showSubscriptionDialog(context, 'admin')) {
        // Handle successful subscription renewal
      } else {
        Navigator.of(context).pushNamedAndRemoveUntil(HomeScreen.route, (route) => false, arguments: 2);
      }
    } else if (!status && userType.toLowerCase() == 'normal') {
      setState(() {
        _isLoading = false;
      });
      await showSubscriptionDialog(context, 'normal');
      Navigator.of(context).pushNamedAndRemoveUntil(HomeScreen.route, (route) => false, arguments: 2);
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _enterpriseSheetsListProvider.enterpriseSheetsList.isEmpty
          ? null
          : PreferredSize(
        preferredSize: const Size.fromHeight(56.0),
        child: AppBar(
          title: Consumer<EnterpriseSheetsListProvider>(
            builder: (context, provider, child) {
              return Center(
                child: Text(
                'Total ${provider.enterpriseSheetsList.length} Sheets',
                style: TextStyle(
                  color: Theme.of(context).primaryColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              );
            },
          ),
          backgroundColor: Colors.white,
        ),
      ),
      body: _isLoading
          ? showProgressIndicator('Fetching Subscription Details')
          : Consumer<EnterpriseSheetsListProvider>(
        builder: (context, provider, child) {
          var sheets = provider.enterpriseSheetsList;
          var users = provider.users;
          usersWidget = users.map((user) => usersList(user)).toList();
          return sheets.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.business_center_rounded,
                        size: 80,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Welcome to Enterprise Edition!',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Create your first sheet to get started',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () async {
                          await showDialog(
                            context: context,
                            builder: (context) {
                              return createNewSheetDialog(context);
                            },
                          );
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Create New Sheet'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: sheets.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 1,
              childAspectRatio: 1.7,
              mainAxisSpacing: 16.0,
            ),
            itemBuilder: (context, index) {
              return _buildTableListItem(context, sheets[index], users);
            },
          );
        },
      ),
      floatingActionButton: _enterpriseSheetsListProvider.enterpriseSheetsList.isEmpty
          ? null
          : FloatingActionButton(
              onPressed: () async {
                await showDialog(
                  context: context,
                  builder: (context) {
                    return createNewSheetDialog(context);
                  },
                );
              },
              tooltip: kAddSheet,
              child: const Icon(Icons.add),
              backgroundColor: Theme.of(context).primaryColor,
              elevation: 4,
            ),
    );
  }

  /// BOC: Method to handle the click event on the list item.
  /// PURPOSE: It will navigate to the Data Entry Screen.
  /// BY: Anurag Chauhan ON 18-04-2024
  /// TASK ID: 148845
  void _onClick(BuildContext context, String id, String sheetName, {bool isPreview = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EnterpriseDataEntrySheet(
          sheetName: sheetName,
          sheetId: id,
          isPreview: isPreview,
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
        builder: (context) => AddOrEditEnterpriseSheetScreen(
          sheetName: sheetName,
          sheetId: id,
        ),
      ),
    );
  }

  /// BOC: Method to Delete the Sheet.
  /// PURPOSE: It will delete the sheet from the database.
  /// BY: Anurag Chauhan ON 18-04-2024
  /// TASK ID: 148845
  Future<void> _deleteSheet(BuildContext context, String sheetId, String sheetName) async {
    final result = await showConfirmationDialog(context, 'Are you sure you want to delete $sheetName?');
    if (result != null && result) {
      await _enterpriseSheetsListProvider.deleteSheet(sheetId);
    }
  }

  /// BOC: Method to Build the List Item.
  /// PURPOSE: It will build the list item for the GridView.
  /// BY: Anurag Chauhan ON 18-04-2024
  /// TASK ID: 148845
  Widget _buildTableListItem(BuildContext context, EnterpriseSheets sheet, List<User> users) {
    return GestureDetector(
      onTap: () {
        _onClick(context, sheet.id!, sheet.sheetName!);
      },
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 0.0, horizontal: 16.0),
                title: Text(
                  sheet.sheetName!,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.more_vert, size: 15),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () async {
                    Database? db = await DatabaseHelper().database;
                    showSheetOptions(
                      context,
                      db!,
                      sheet.sheetName!,
                      sheet.id.toString(),
                      _editSheet,
                      _deleteSheet,
                      _onClick,
                      kAppType3,
                    );
                  },
                ),
              ),
            ),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                      child: Row(
                        children: [
                          Icon(Icons.person, size: 18, color: Colors.grey[700]),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              sheet.ownerName!,
                              style: TextStyle(fontSize: 13, color: Colors.grey[800]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                      child: Row(
                        children: [
                          Icon(Icons.business, size: 18, color: Colors.grey[700]),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${sheet.enterpriseName!} ($uniqueId)',
                              style: TextStyle(fontSize: 13, color: Colors.grey[800]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today, size: 18, color: Colors.grey[700]),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Last Modified: ${sheet.modifiedDate!}',
                              style: TextStyle(fontSize: 13, color: Colors.grey[800]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                      child: GestureDetector(
                        onTap: () async {
                          await showUsersDialog(context, users);
                        },
                        child: Row(
                          children: [
                            Icon(Icons.supervised_user_circle, size: 18, color: Colors.grey[700]),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: usersWidget,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget usersList(User user) {
    Color randomColor = getColorFromUserName(user.userName);
    return Padding(
      padding: const EdgeInsets.all(3.0),
      child: Tooltip(
        message: user.userName,
        child: CircleAvatar(
          radius: 12,
          child: Text(
            user.userName[0].toUpperCase(),
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: randomColor,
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
                color: Theme.of(context).primaryColor,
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
                  Expanded(
                    child: const Text(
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
                      backgroundColor: Theme.of(context).primaryColor,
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
                      Navigator.push(context, MaterialPageRoute(builder: (context) => ImportExcelCSVFile(module: kAppType3,))).then(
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
/// EOC: Optimize and standardize the UI/UX comments.