import 'dart:io' show Platform;
import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/database/table_enterprises.dart';
import 'package:barcodetosheet/helper/firebase_session_helper.dart';
import 'package:barcodetosheet/helper/local_shared_preferences.dart';
// BOC: Fix for GitHub Issue #21 - bcrypt password hashing
import 'package:barcodetosheet/helper/password_helper.dart';
// EOC: Fix for GitHub Issue #21
import 'package:barcodetosheet/screen/enterprise/subscription_payment.dart';
import 'package:barcodetosheet/screen/home/home_screen.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../database/database_helper.dart';
import '../../model/enterprise/user.dart';
import '../../model/enterprise_login.dart';
import '../../provider/in_app_billing_provider.dart';
import '../common/stepper_control.dart';
import '../common/widgets.dart';
import 'add_users.dart';

/// BOC: Enterprise Setup
/// PURPOSE: This screen will show the enterprise setup activity where user can setup the enterprise.
/// BY: Anurag Chauhan ON 16-05-2024
/// PM ID: 148845
class EnterpriseSetup extends StatefulWidget {
  static const route = 'enterprise_setup';
  const EnterpriseSetup({super.key});

  @override
  State<EnterpriseSetup> createState() => _EnterpriseSetupState();
}

class _EnterpriseSetupState extends State<EnterpriseSetup> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool _isLoading = false;
  List<StoreProduct> _products = [];
  List<User> _users = [];

  final _formKey = GlobalKey<FormState>();
  final _enterpriseNameController = TextEditingController();
  final _enterpriseIdController = TextEditingController();
  final _adminNameController = TextEditingController();
  final _adminEmailController = TextEditingController();
  final _adminPasswordController = TextEditingController();
  bool isObscure = true;
  final _addUsersKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    getProducts();
  }

  Future<void> getProducts() async {
    final prods = await Provider.of<InAppBillingProvider>(context, listen: false).getSubs();
    setState(() {
      _products = prods;
    });
  }

  Future<void> _nextStep() async {
    if (_isLoading) {
      return;
    }
    if (_currentStep == 1 && !_formKey.currentState!.validate()) {
      return;
    }

    if(_currentStep == 2){
      if(_products.isEmpty){
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('No products available'),
        ));
        return;
      }
      if(!Provider.of<InAppBillingProvider>(context, listen: false).isSubscribed){
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Please subscribe to a plan'),
        ));
        return;
      }
    }

    if (_currentStep == 1 && !await _checkUniqueEnterpriseId()) {
      return;
    }

    if(_currentStep == 3){
      await _registerAdmin();
      if(!_addUsersKey.currentState!.validate()){
        return;
      }
      if(await _registerUsers(_users)){
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Users added successfully'),
        ));
        Navigator.pushReplacementNamed(context, HomeScreen.route, arguments: 2);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to add users'),
        ));
        return;
      }
    }

    if (_currentStep < 3) {
      setState(() {
        _currentStep += 1;
        _pageController.nextPage(
          duration: Duration(milliseconds: 300),
          curve: Curves.ease,
        );
      });
    } else {
      Navigator.pop(context);
    }
  }

  void _previousStep() {
    if (_isLoading) {
      return;
    }
    if (_currentStep > 0) {
      setState(() {
        _currentStep -= 1;
        _pageController.previousPage(
          duration: Duration(milliseconds: 300),
          curve: Curves.ease,
        );
      });
    }
  }

  void _skipSetup() {
    if (_isLoading) {
      return;
    }
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Exit Setup'),
        content: Text('Are you sure you want to quit the setup?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('No'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: Text('Yes'),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSteps() {
    return [
      Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image(
              image: AssetImage('assets/images/welcome_screen_icon.png'),
              height: 200,
              width: 200,
              fit: BoxFit.contain,
            ),
            Text(
              'Setup an Enterprise',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(8.0),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Enterprise Details',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                SizedBox(height: 20),
                CustomTextFormField(
                  controller: _enterpriseNameController,
                  labelText: 'Enterprise Name*',
                  validationMessage: 'Please enter a name',
                ),
                CustomTextFormField(
                  controller: _enterpriseIdController,
                  labelText: 'Unique Enterprise Id*',
                  validationMessage: 'Please enter a unique id',
                  isId: true,
                ),
                CustomTextFormField(
                  controller: _adminNameController,
                  labelText: 'Set Admin Name*',
                  validationMessage: 'Please enter the admin name',
                ),
                CustomTextFormField(
                  controller: _adminEmailController,
                  labelText: 'Set Admin Email*',
                  validationMessage: 'Please enter the admin email',
                  isEmail: true,
                ),
                CustomTextFormField(
                  controller: _adminPasswordController,
                  labelText: 'Set Admin Password*',
                  isObscure: true,
                  isId: true,
                  validationMessage: 'Please enter the admin password',
                ),
              ],
            ),
          ),
        ),
      ),
      SubscriptionPayment(products: _products, onProductSelected: (product) async {
        try {
          setState(() {
            _isLoading = true;
          });
          final data = await Purchases.purchaseStoreProduct(product);
          print('Data: ${data.toJson()}');
          if(data.activeSubscriptions.isNotEmpty && data.activeSubscriptions.contains(product.identifier)) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Subscribed to ${product.title}'),
            ));
            final updatedProds = await Provider.of<InAppBillingProvider>(context, listen: false).getSubs();
            setState(() {
              _isLoading = false;
              _products = updatedProds;
            });
            LocalSharedPreference().setEnterpriseName(_enterpriseNameController.text);
            LocalSharedPreference().setEnterpriseUniqueId(_enterpriseIdController.text);
            LocalSharedPreference().setAdminEmail(_adminEmailController.text);
            LocalSharedPreference().setAdminPassword(_adminPasswordController.text);
            LocalSharedPreference().setNoOfUsers(extractIntFromString(product.title.split(':').first));
            await _registerEnterprise(product, data);
          }
        }
        catch(e, stackTrace){
          print(e);
          print(stackTrace);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Subscription failed'),
          ));
          setState(() {
            _isLoading = false;
          });
          print(e);
        }
      },
      ),
      AddUsers(formKey: _addUsersKey, onUsersChanged: (List<User> users ) {
        _users = users;
      },),
    ];
  }

  Future<bool> _checkUniqueEnterpriseId() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final enterprises = FirebaseDatabase.instance.ref().child('enterprises');
      final snapshot = await enterprises.orderByChild('unique_enterprise_id').equalTo(_enterpriseIdController.text).once();

      if (snapshot.snapshot.exists) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Enterprise Id already exists. Please choose a different one.'),
        ));
        return false;
      }
      return true;
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<bool> _registerEnterprise(StoreProduct product, CustomerInfo data) async {
    setState(() {
      _isLoading = true;
    });
    try {
      final enterprises = FirebaseDatabase.instance.ref().child('enterprises');
      final id = enterprises.push().key;
      LocalSharedPreference().setFirebaseEnterpriseId(id!);
      final enterprise = {
        'created_date': getCurrentDateTime(),
        'enterprise_name': _enterpriseNameController.text,
        'has_subscription': true,
        'id': id,
        'modified_date': getCurrentDateTime(),
        'number_of_users': extractIntFromString(product.identifier),
        'owner_id' : _adminEmailController.text,
        'owner_name': _adminNameController.text,
        'purchase_sku': product.identifier.split(':').first,
        'purchase_token' : await LocalSharedPreference().getPurchaseToken(),
        'subscription_expiry_date' : "",
        'subscription_platform': Platform.operatingSystem == 'android' ? 'Android' : 'iOS',
        'unique_enterprise_id': _enterpriseIdController.text,
      };
      LocalSharedPreference().setUserType('Admin');
      LocalSharedPreference().setUserName(_adminNameController.text);
      LocalSharedPreference().setEmailId(_adminEmailController.text);
      LocalSharedPreference().setPurchaseSku(product.identifier.split(':').first);
      await enterprises.update({id: enterprise});
      return true;
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _registerAdmin() async {
    final enterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
    final encodedEmail = encodeEmail(_adminEmailController.text);
    final dbRefUsers = FirebaseDatabase.instance.ref().child('users').child(enterpriseId);
    // BOC: Fix for GitHub Issue #21 - Use bcrypt instead of MD5
    // BY: Claude Code on 29-12-2025
    final hashedPassword = PasswordHelper.hashPassword(_adminPasswordController.text);
    // EOC: Fix for GitHub Issue #21
    final currentDateTime = getCurrentDateTime();

    final userMap = {
      'created_date': currentDateTime,
      'email_id': _adminEmailController.text,
      'id': encodedEmail,
      'modified_date': currentDateTime,
      'password': hashedPassword,
      'user_name': _adminNameController.text,
      'user_type': 'Admin',
      'enterprise_id': enterpriseId,
      'enterprise_name': _enterpriseNameController.text,
    };

    await dbRefUsers.child(encodedEmail).set(userMap);

    // BOC: Create Firebase session for security rules (Phase 2)
    // BY: Claude Code on 28-12-2025
    await FirebaseSessionHelper().createSession(
      enterpriseId: enterpriseId,
      email: _adminEmailController.text,
      userType: 'Admin',
    );
    // EOC: Create Firebase session

    final db = (await DatabaseHelper().database)!;
    await TableEnterprises().insertEnterpriseLogin(db, EnterpriseLogin(
      id: 1,
      enterpriseId: await LocalSharedPreference().getEnterpriseUniqueId(),
      enterpriseName: _enterpriseNameController.text,
      emailId: _adminEmailController.text,
      subscriptionPlatform: Platform.operatingSystem == 'android' ? 'Android' : 'iOS',
      createdDate: currentDateTime,
      modifiedDate: currentDateTime,
    ));
  }

  Future<bool> _registerUsers(List<User> users) async {
    String enterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
    final dbRefMapUserEnterprise = FirebaseDatabase.instance.ref().child('enterprise_users_map');
    final dbRefUsers = FirebaseDatabase.instance.ref().child('users').child(enterpriseId);
    String currentDateTime = getCurrentDateTime();

    try {
      for (var user in users) {
        String encodedEmail = encodeEmail(user.emailId);
        String hashedPassword = generateMD5Hash(user.password);

        final userMap = {
          'created_date': currentDateTime,
          'email_id': user.emailId,
          'id': encodedEmail,
          'modified_date': currentDateTime,
          'password': hashedPassword,
          'user_name': user.userName,
          'user_type': 'Normal',
          'enterprise_id': enterpriseId,
          'enterprise_name': await LocalSharedPreference().getEnterpriseName(),
        };

        await dbRefUsers.child(encodedEmail).set(userMap);

        dbRefMapUserEnterprise.child(encodedEmail);
        final enterpriseUsersMapId = dbRefMapUserEnterprise.push().key;

        final mapUserEnterprise = {
          'created_date': getCurrentDateTime(),
          'enterprise_name': await LocalSharedPreference().getEnterpriseName(),
          'has_subscription': true,
          'id': enterpriseUsersMapId,
          'modified_date': getCurrentDateTime(),
          'number_of_users': await LocalSharedPreference().getNoOfUsers(),
          'owner_id' : await LocalSharedPreference().getAdminEmail(),
          'owner_name': await LocalSharedPreference().getAdminName(),
          'purchase_sku': await LocalSharedPreference().getPurchaseSku(),
          'purchase_token' : await LocalSharedPreference().getPurchaseToken(),
          'subscription_expiry_date' : "",
          'subscription_platform': Platform.operatingSystem == 'android' ? 'Android' : 'iOS',
          'unique_enterprise_id': await LocalSharedPreference().getEnterpriseUniqueId(),
        };
        await dbRefMapUserEnterprise.child(encodedEmail).push().set(mapUserEnterprise);
      }
      LocalSharedPreference().setIsLoggedIn(true);
      return true;
    } catch (e, stackTrace) {
      print(stackTrace);
      print(e);
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () {
        return Future.value(false);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/images/title_background.jpg'),
                    fit: BoxFit.cover,
                  ),
                ),
                child: _currentStep == 2 ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.monetization_on, size: 150,),
                    Text(
                      'Select Subscription',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                      ),
                    ),
                  ],
                ) :  Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Text(
                      _currentStep == 0 ? 'Welcome' : _currentStep == 1 ? 'Add An Enterprise' : _currentStep == 2 ? 'Select Subscription' : 'Add Users',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                      ),
                    ),
                  ),
                ),
              ),
              if (_isLoading)
                LinearProgressIndicator(
                  color: Theme.of(context).primaryColor,
                ),
              Expanded(
                child: PageView(
                  physics: NeverScrollableScrollPhysics(),
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() {
                      _currentStep = index;
                    });
                  },
                  children: _buildSteps(),
                ),
              ),
              StepperControls(
                currentStep: _currentStep,
                onNextPressed: _nextStep,
                onBackPressed: _previousStep,
                onSkipPressed: _skipSetup,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
