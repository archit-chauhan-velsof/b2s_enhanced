import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'package:barcodetosheet/helper/local_shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

bool isConfigured = false; // Added code to check if App Billing is already configured
Future<void> initPlatformState() async {
  var configuration;
  if(!isConfigured){
  if(Platform.isAndroid)
    configuration = PurchasesConfiguration('goog_uLgAVaFztklGzQBhHgoLJzyGJii');
  else if(Platform.isIOS)
    configuration = PurchasesConfiguration('appl_jMesDKlardXqhZrnUHytZKRzgsY');
  await Purchases.configure(configuration);
  isConfigured = true;
  } // Updated the code to configure the Purchases configuration only once.
  final customerInfo = await Purchases.getCustomerInfo();
  log('Customer info: ${customerInfo.toJson()}');
}

class IAPConnection {
  static InAppPurchase? _instance;
  static set instance(InAppPurchase value) {
    _instance = value;
  }

  static InAppPurchase get instance {
    _instance ??= InAppPurchase.instance;
    return _instance!;
  }
}


/// BOC: In-App Billing Provider
/// PURPOSE: To provide the in-app billing functionality
/// BY: Anurag Chauhan ON 10-05-2024
/// TASK ID: 148845
class InAppBillingProvider extends ChangeNotifier {
  bool _isProUser = false;
  bool _isProPlusUser = false;
  bool _isProPlusPlusUser = false; // Adding new product namely 'pro_plus_plus' by Archit on 18-12-2025
  bool _isCalculatedFieldPurchased = false; // Adding new product namely 'calculate_field' by Archit on 18-12-2025
  bool _isSubscribed = false;
  late CustomerInfo _customerInfo;
  List<String> activePurchasedProducts = [];
  List<StoreProduct> _products = [];
  late StreamSubscription<List<PurchaseDetails>> _subscription;

  InAppBillingProvider() {
    initPlatformState().then((_) {
      Purchases.addCustomerInfoUpdateListener(_onCustomerInfoUpdate);
      loadPurchases();
      getPurchasableProducts();
    });
    final Stream<List<PurchaseDetails>> purchaseUpdated = IAPConnection.instance.purchaseStream;
    _subscription = purchaseUpdated.listen((purchaseDetailsList) {
      _listenToPurchaseUpdated(purchaseDetailsList);
    }, onDone: () {
      _subscription.cancel();
    }, onError: (error) {
      // Handle the error
    });
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  bool get isProUser => _isProUser;
  bool get isProPlusUser => _isProPlusUser;
  bool get isProPlusPlusUser => _isProPlusPlusUser; // Adding getter for new product namely 'pro_plus_plus' by Archit on 18-12-2025
  bool get isCalculatedFieldAllowed => _isCalculatedFieldPurchased; // Adding getter for new product namely 'calculate_field' by Archit on 18-12-2025
  bool get isSubscribed => _isSubscribed;
  List<StoreProduct> get products => _products;
  List<String> get activePurchasedProductsList => activePurchasedProducts;

  Future<List<StoreProduct>> getPurchasableProducts() async {
    _products = await getProducts();
    print("=============");
    print(_products[0]);
    print(_products[1]);
    print(_products[2]);
    print(_products[3]);
    print(_products[4]);
    print("============");
    notifyListeners();
    return _products;
  }

  Future<void> buy(StoreProduct product) async {
    try {
      final purchaserInfo = await Purchases.purchaseStoreProduct(product);
      _updateProStatus(purchaserInfo);
      notifyListeners();
    } catch (e, stackTrace) {
      log('Error during purchase: $e');
      Sentry.captureException(e, stackTrace: stackTrace);
    }
  }

  Future<void> _onCustomerInfoUpdate(CustomerInfo customerInfo) async {
    _customerInfo = customerInfo;
    await _updateActivePurchasedProducts();
  }

  Future<void> loadPurchases() async {
    try {
      _customerInfo = await Purchases.getCustomerInfo();
      await _updateActivePurchasedProducts();
    } catch (e, stackTrace) {
      log('Error loading purchases: $e');
      Sentry.captureException(e, stackTrace: stackTrace);
    }
  }

  Future<void> _updateActivePurchasedProducts() async {
    List<String> activePurchasedProducts = [];
    _customerInfo.entitlements.active.forEach((key, value) {
      activePurchasedProducts.add(value.productIdentifier);
    });
    this._isSubscribed = _customerInfo.activeSubscriptions.isNotEmpty;
    this.activePurchasedProducts = activePurchasedProducts;
    log('Active products: $activePurchasedProducts');
    if(Platform.isIOS){
      _isProUser = activePurchasedProducts.contains('com.velsof.BarcodeToSheet.RemoveAds1');
      _isProPlusUser = activePurchasedProducts.contains('com.velsof.BarcodeToSheet.UnlockProPlus');
    // TODO: Add pro-plus-plus for iOS
    }
    else if(Platform.isAndroid){
      _isProUser = activePurchasedProducts.contains('remove_ads');
      _isProPlusUser = activePurchasedProducts.contains('pro_plus_pack');
      _isProPlusPlusUser = activePurchasedProducts.contains('pro_plus_plus_pack');
      _isCalculatedFieldPurchased = activePurchasedProducts.contains('calculated_field');
    }
    // BOC: Added logic to remove ads for proPlusPlus as well, By Archit on 18-12-2025
    if(_isProUser || _isProPlusUser || _isProPlusPlusUser){
      await LocalSharedPreference().setShowAds(false);
    }
    else if(!_isProUser && !_isProPlusUser && _isProPlusPlusUser){
      await LocalSharedPreference().setShowAds(true);
    }
    // EOC: Added logic to remove ads for proPlusPlus as well, By Archit on 18-12-2025
    else{
      await LocalSharedPreference().setShowAds(true);
    }
    notifyListeners();
  }

  void _updateProStatus(CustomerInfo customerInfo) {
    activePurchasedProducts = customerInfo.entitlements.active.keys.toList();
    print('xyz purchased products $activePurchasedProducts');
    if(Platform.isIOS){
      _isProUser = activePurchasedProducts.contains('com.velsof.BarcodeToSheet.RemoveAds1');
      _isProPlusUser = activePurchasedProducts.contains('com.velsof.BarcodeToSheet.UnlockProPlus');
    //   TODO
    }
    else {
      _isProUser = activePurchasedProducts.contains('remove_ads');
      _isProPlusUser = activePurchasedProducts.contains('pro_plus_pack');
      _isProPlusPlusUser = activePurchasedProducts.contains('pro_plus_plus');
      _isCalculatedFieldPurchased = activePurchasedProducts.contains('calculated_field');
    }
  }

  Future<List<StoreProduct>> getProducts() async {
    try {
      const androidProductIds = ['remove_ads', 'pro_plus_pack', 'pro_plus_pack_fake','pro_plus_plus','calculated_field'];
      const iosProductIds = ['com.velsof.BarcodeToSheet.RemoveAds1', 'com.velsof.BarcodeToSheet.UnlockProPlus']; //TODO: Pro Plus Plus product to be added for iOS
      if(Platform.isIOS)
        return await Purchases.getProducts(iosProductIds, productCategory: ProductCategory.nonSubscription);
      else
        return await Purchases.getProducts(androidProductIds, productCategory: ProductCategory.nonSubscription);
    } catch (e, stackTrace) {
      log('Error fetching products: $e');
      Sentry.captureException(e, stackTrace: stackTrace);
      return [];
    }
  }

  Future<List<StoreProduct>> getSubs() async {
    try {
      const androidIdentifiers = [
        'enterprise_one_month_3_users', 'enterprise_one_month_5_users',
        'enterprise_one_month_10_users', 'enterprise_one_month_15_users',
        'enterprise_one_month_20_users', 'enterprise_one_month_25_users',
        'enterprise_one_month_30_users', 'enterprise_one_month_35_users',
        'enterprise_one_month_50_users', 'enterprise_one_month_75_users',
        'enterprise_one_month_100_users'
      ];
      const iosIdentifiers = [
        'com.velsof.BarcodeToSheet.EnterpriseThreeUsers', 'com.velsof.BarcodeToSheet.EnterpriseFiveUsers',
        'com.velsof.BarcodeToSheet.EnterpriseTenUsers', 'com.velsof.BarcodeToSheet.EnterpriseFifteenUsers',
        'com.velsof.BarcodeToSheet.EnterpriseTwentyUsers', 'com.velsof.BarcodeToSheet.EnterpriseTwentyFiveUsers',
        'com.velsof.BarcodeToSheet.EnterpriseThirtyUsers2', 'com.velsof.BarcodeToSheet.EnterpriseThirtyFiveUsers',
        'com.velsof.BarcodeToSheet.EnterpriseFiftyUsers', 'com.velsof.BarcodeToSheet.EnterpriseSeventyFiveUsers2',
        'com.velsof.BarcodeToSheet.EnterpriseHundredUsers'
      ];
      List<StoreProduct> products = [];
      if(Platform.isIOS){
        products = await Purchases.getProducts(iosIdentifiers, productCategory: ProductCategory.subscription);
      }
      else if(Platform.isAndroid){
        products = await Purchases.getProducts(androidIdentifiers, productCategory: ProductCategory.subscription);
      }
      products.sort((a, b) => a.price.compareTo(b.price));
      return products;
    } catch (e, stackTrace) {
      log('Error fetching subscription products: $e');
      Sentry.captureException(e, stackTrace: stackTrace);
      return [];
    }
  }

  void _listenToPurchaseUpdated(List<PurchaseDetails> purchaseDetailsList) {
    print('Purchase details: $purchaseDetailsList');
    for (final PurchaseDetails purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.purchased) {
        final String purchaseToken = purchaseDetails.verificationData.serverVerificationData;
        if (purchaseDetails.productID.contains('month')) {
          print('Subscribed');
          LocalSharedPreference().setPurchaseToken(purchaseToken);
        }
      }
      if (purchaseDetails.pendingCompletePurchase) {
        IAPConnection.instance.completePurchase(purchaseDetails);
      }
    }
  }
}
/// EOC: In-App Billing Provider
