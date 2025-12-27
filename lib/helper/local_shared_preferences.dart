import 'package:barcodetosheet/common/common_methods.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// BOC: Local Shared Preferences
/// PURPOSE: To store and retrieve local shared preferences
/// BY: Anurag Chauhan ON 20-05-2024
/// PM ID: 148845
class LocalSharedPreference {
  final String showUnique = 'show_unique_message';
  final String showScanner = 'show_scannable_message';
  final String torchMode = 'torch_mode';
  final String enterpriseName = 'enterprise_name';
  final String enterpriseId = 'enterprise_id';
  final String adminName = 'enterprise_admin_name';
  final String adminEmail = 'enterprise_admin_email';
  final String noOfUsers = 'no_of_users';
  final String password = 'password';
  final String showAds = 'show_ads';
  final String firebaseEnterpriseId = 'firebase_enterprise_id';
  final String userType = 'user_type';
  final String userName = 'user_name';
  final String emailId = 'email_id';
  final String isLoggedIn = 'is_logged_in';
  final String purchaseToken = 'purchase_token';
  final String purchaseSku = 'purchase_sku';
  final String isSubscribed = 'is_subscribed';
  static const String _tokenKey = 'auth_token';

  static final LocalSharedPreference _instance =
      LocalSharedPreference._internal();

  factory LocalSharedPreference() {
    return _instance;
  }

  LocalSharedPreference._internal();

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<void> setIsSubscribed(bool value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setBool(this.isSubscribed, value);
  }

  Future<bool> getIsSubscribed() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(this.isSubscribed) ?? false;
  }

  Future<void> setPurchaseSku(String sku) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString(this.purchaseSku, sku);
  }

  Future<String> getPurchaseSku() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(this.purchaseSku) ?? '';
  }

  Future<void> setPurchaseToken(String token) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString(this.purchaseToken, token);
  }

  Future<String> getPurchaseToken() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(this.purchaseToken) ?? '';
  }

  Future<void> setUserType(String type) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString(this.userType, type);
  }

  Future<String> getUserType() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(this.userType) ?? '';
  }

  Future<void> setUserName(String name) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString(this.userName, name);
  }

  Future<String> getUserName() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(this.userName) ?? '';
  }

  Future<void> setEmailId(String email) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString(this.emailId, email);
  }

  Future<String> getEmailId() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(this.emailId) ?? '';
  }

  Future<void> setIsLoggedIn(bool value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setBool(this.isLoggedIn, value);
  }

  Future<bool> getIsLoggedIn() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(this.isLoggedIn) ?? false;
  }


  Future<void> setShowUniqueMessage(bool value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setBool(this.showUnique, value);
  }

  Future<bool> getShowUniqueMessage() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(this.showUnique) ?? true;
  }

  Future<void> setShowScannerMessage(bool value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setBool(this.showScanner, value);
  }

  Future<bool> getShowScannerMessage() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(this.showScanner) ?? true;
  }

  Future<void> setTorchMode(bool value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setBool(this.torchMode, value);
  }

  Future<bool> getTorchMode() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(this.torchMode) ?? false;
  }

  Future<void> setEnterpriseName(String name) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString(this.enterpriseName, name);
  }

  Future<String> getEnterpriseName() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(this.enterpriseName) ?? '';
  }

  Future<void> setEnterpriseUniqueId(String id) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString(this.enterpriseId,id);
  }

  Future<String> getEnterpriseUniqueId() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(this.enterpriseId) ?? '';
  }

  Future<void> setAdminName(String name) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString(this.adminName, name);
  }

  Future<String> getAdminName() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(this.adminName) ?? '';
  }

  Future<void> setAdminEmail(String email) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString(this.adminEmail, email);
  }

  Future<String> getAdminEmail() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(this.adminEmail) ?? '';
  }

  Future<void> setNoOfUsers(int noOfUsers) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setInt(this.noOfUsers, noOfUsers);
  }

  Future<int> getNoOfUsers() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getInt(this.noOfUsers) ?? 0;
  }

  Future<void> setAdminPassword(String password) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    password = generateMD5Hash(password);
    prefs.setString(this.password, password);
  }

  Future<String> getAdminPassword() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(this.password) ?? '';
  }

  Future<void> setShowAds(bool value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setBool(this.showAds, value);
  }

  Future<bool> getShowAds() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(this.showAds) ?? true;
  }

  Future<void> setFirebaseEnterpriseId(String id) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setString(this.firebaseEnterpriseId,id);
  }

  Future<String> getFirebaseEnterpriseId() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(this.firebaseEnterpriseId) ?? '';
  }

  Future<void> clearAll() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.clear();
  }

}
/// EOC: Local Shared Preferences
