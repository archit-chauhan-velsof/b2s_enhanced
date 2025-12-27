import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/helper/local_shared_preferences.dart';
import 'package:barcodetosheet/provider/in_app_billing_provider.dart';
import 'package:barcodetosheet/screen/enterprise/add_users.dart';
import 'package:barcodetosheet/screen/enterprise/change_password_screen.dart';
import 'package:barcodetosheet/screen/enterprise/introductory_screen.dart';
import 'package:barcodetosheet/screen/enterprise/subscription_payment.dart';
import 'package:barcodetosheet/screen/pro/inventory_sheets_grid.dart';
import 'package:barcodetosheet/screen/exported_files_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/models/store_product_wrapper.dart';
import '../../common/Ads/banners_ads.dart';
import '../../common/constants.dart';
import '../../database/database_helper.dart';
import '../../database/table_enterprises.dart';
import '../../debugDatabaseViewer.dart';
import '../../model/enterprise_login.dart';
import '../../provider/theme_provider.dart';
import '../enterprise/enterprise_sheets_screen.dart';
import '../standard/sheets_grid.dart';
import '../../provider/export_provider.dart';

/// BOC: Home Screen
/// PURPOSE: This screen will be the home screen of the app and will show the list of Sheets created by the user.
///          It consists of 3 tabs: Standard, Pro+ and Enterprise. For different types of users.
/// BY: Anurag Chauhan ON 19-04-2024
/// TASK ID: 148845
class HomeScreen extends StatefulWidget {
  static const route = 'home_screen';
  final int index;

  const HomeScreen({this.index = 0});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  static const int NUM_TABS = 4;
  late TabController _tabController;
  bool isLoggedIn = false;
  String _userType = '';
  List<StoreProduct> products = [];
  List<EnterpriseLogin> _enterpriseLogins = [];
  bool isPro = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeData();

    // Ensure initial index is within bounds
    final initialIndex = widget.index.clamp(0, NUM_TABS - 1);
    _tabController = TabController(
      length: NUM_TABS,
      vsync: this,
      initialIndex: initialIndex,
    );

    _tabController.addListener(() {
      isPro =
          Provider.of<InAppBillingProvider>(context, listen: false).isProUser ||
              Provider.of<InAppBillingProvider>(context, listen: false)
                  .isProPlusUser;
      if (_tabController.indexIsChanging) {
        return;
      }
      setState(() {
        if (_tabController.index >= 0 && _tabController.index < 3) {
          Provider.of<ThemeNotifier>(context, listen: false)
              .setTheme(kTabThemes[_tabController.index], ThemeMode.light);
        }
      });
      if (_tabController.index == 1 && !isPro) {
        showUpgradeToProPlusDialog(context);
      }
      if (_tabController.index == 2 &&
          !isLoggedIn &&
          _enterpriseLogins.isEmpty) {
        showAddAnEnterpriseDialog(context);
      }
    });
  }

  Future<void> _initializeData() async {
    // Initialize ExportProvider
    Future.microtask(() {
      Provider.of<ExportProvider>(context, listen: false).initialize();
    });
    
    await getLoggedInStatus();
    setState(() {
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> getLoggedInStatus() async {
    final db = (await DatabaseHelper().database)!;
    _enterpriseLogins = await TableEnterprises().getAllLoggedInEnterprises(db);
    print('Getting logged in status');
    final isLoggedIn = await LocalSharedPreference().getIsLoggedIn();
    print('Is logged in: $isLoggedIn');
    _userType = await LocalSharedPreference().getUserType();
    final prods = await Provider.of<InAppBillingProvider>(context, listen: false).getSubs();
    setState(() {
      this.isLoggedIn = isLoggedIn;
      this.products = prods;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _buildAppBar(),
      body: _isLoading 
          ? _buildLoadingIndicator() 
          : _buildMainContent(),
    );
  }

  Widget _buildLoadingIndicator() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: Theme.of(context).primaryColor,
          ),
          SizedBox(height: 16),
          Text(
            'Loading your workspace...',
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: Theme.of(context).primaryColor,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.2),
          ),
          child: Icon(
            Icons.edit_document,
            color: Colors.white,
          ),
        ),
      ),
      title: Text(
        "Barcode To Sheet",
        style: TextStyle(
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
      actions: _buildAppBarActions(),
    );
  }

  List<Widget> _buildAppBarActions() {
    return [
      if (_tabController.index == 2 && isLoggedIn) ...[
        if (_userType.toLowerCase() == 'admin')
          IconButton(
            onPressed: () {
              Navigator.push(context,
                  MaterialPageRoute(builder: (context) => AddUsers()));
            },
            icon: Icon(Icons.person_add_alt_1_rounded),
            tooltip: 'Add Users',
          ),
        if (_userType.toLowerCase() == 'admin')
          IconButton(
            onPressed: () async {
              products = await Provider.of<InAppBillingProvider>(context,
                      listen: false)
                  .getSubs();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SubscriptionPayment(
                    products: products,
                  ),
                ),
              ).then((value) => print('value: $value'));
            },
            icon: Icon(Icons.shopping_cart_rounded),
            tooltip: 'Subscription',
          ),
        // IconButton(
        //   onPressed: () {
        //     Navigator.push(
        //       context,
        //       MaterialPageRoute(
        //           builder: (context) => ChangePasswordScreen()),
        //     );
        //   },
        //   icon: Icon(Icons.lock_outline),
        //   tooltip: 'Change Password',
        // ),
        IconButton(
          onPressed: () {
            _showLogoutConfirmation();
          },
          icon: Icon(Icons.logout),
          tooltip: 'Logout',
        ),
      ],
      IconButton(
        onPressed: () async {
          /// show menu to for the help, pricing, setting, share, invite friends, rate the app, and about us
          await showSettingsMenu(context);
        },
        icon: Icon(Icons.more_vert_rounded),
        tooltip: 'More Options',
      ),
      // TODO:To removed the db viewer
      IconButton(
        onPressed: () async {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DebugDatabaseViewer()),
          );
        },
        icon: Icon(Icons.data_array),
        tooltip: 'More Options',
      ),
    ];
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text('Logout'),
        content: Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              LocalSharedPreference().setIsLoggedIn(false);
              setState(() {
                isLoggedIn = false;
              });
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text('Logout'),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return Consumer<InAppBillingProvider>(
      builder: (context, provider, child) {
        return Column(
          children: [
            _buildTabBar(provider),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                  child: TabBarView(
                    physics: NeverScrollableScrollPhysics(),
                    controller: _tabController,
                    children: [
                      SheetsGridScreen(), // Standard Tab View
                      InventorySheetsGridScreen(), // Pro+ Tab View
                      isLoggedIn
                          ? EnterpriseSheetsGridScreen()
                          : EnterpriseIntroductoryScreen(), // Enterprise Tab View
                      ExportedFilesScreen(), // Exported Files Tab View
                    ],
                  ),
                ),
              ),
            ),
            if (_tabController.index != 2)
              if (!(provider.isProPlusUser || provider.isProUser))
                const BannerAds(),
          ],
        );
      },
    );
  }

  Widget _buildTabBar(InAppBillingProvider provider) {
    isPro = provider.isProUser || provider.isProPlusUser;
    
    return Container(
      color: Theme.of(context).primaryColor,
      padding: EdgeInsets.only(top: 8, left: 8, right: 8),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        margin: EdgeInsets.only(bottom: 16),
        child: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          labelColor: Theme.of(context).primaryColor,
          unselectedLabelColor: Colors.white,
          labelStyle: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          unselectedLabelStyle: TextStyle(
            fontWeight: FontWeight.normal,
            fontSize: 12,
          ),
          isScrollable: false,
          tabs: [
            _buildTab(kAppType1, Icons.description),
            _buildTab(isPro ? 'Pro' : kAppType2, Icons.inventory_2),
            _buildTab(kAppType3, Icons.business),
            _buildTab('Files', Icons.folder_open),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(String text, IconData icon) {
    return Tab(
      height: 40,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16),
              SizedBox(width: 4),
              Text(
                text,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// EOC: Home Screen
