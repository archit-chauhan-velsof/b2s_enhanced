import 'package:barcodetosheet/common/common_methods.dart';
// BOC: Fix for GitHub Issue #21 - bcrypt password hashing
import 'package:barcodetosheet/helper/password_helper.dart';
// EOC: Fix for GitHub Issue #21
import 'package:shared_preferences/shared_preferences.dart';
// BOC: Fix for GitHub Issue #29 - Secure storage for sensitive data
// BY: Claude Code on 29-12-2025
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// EOC: Fix for GitHub Issue #29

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

  // BOC: Fix for GitHub Issue #29 - Secure storage instance
  // PURPOSE: Use encrypted storage for sensitive data (passwords, tokens)
  // BY: Claude Code on 29-12-2025
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
  );
  // Secure storage keys
  static const String _securePasswordKey = 'secure_password';
  static const String _securePurchaseTokenKey = 'secure_purchase_token';
  static const String _secureAuthTokenKey = 'secure_auth_token';
  // EOC: Fix for GitHub Issue #29

  static final LocalSharedPreference _instance =
      LocalSharedPreference._internal();

  factory LocalSharedPreference() {
    return _instance;
  }

  LocalSharedPreference._internal();

  // BOC: Fix for GitHub Issue #29 - Use secure storage for auth token
  // BY: Claude Code on 29-12-2025
  Future<String?> getToken() async {
    // Try secure storage first, fall back to SharedPreferences for migration
    String? secureToken = await _secureStorage.read(key: _secureAuthTokenKey);
    if (secureToken != null) return secureToken;

    // Migration: read from old location and move to secure storage
    final prefs = await SharedPreferences.getInstance();
    String? oldToken = prefs.getString(_tokenKey);
    if (oldToken != null) {
      await _secureStorage.write(key: _secureAuthTokenKey, value: oldToken);
      await prefs.remove(_tokenKey); // Remove from insecure storage
    }
    return oldToken;
  }

  Future<void> setToken(String token) async {
    await _secureStorage.write(key: _secureAuthTokenKey, value: token);
  }

  Future<void> clearToken() async {
    await _secureStorage.delete(key: _secureAuthTokenKey);
    // Also clear from old location if exists
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }
  // EOC: Fix for GitHub Issue #29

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

  // BOC: Fix for GitHub Issue #29 - Use secure storage for purchase token
  // BY: Claude Code on 29-12-2025
  Future<void> setPurchaseToken(String token) async {
    await _secureStorage.write(key: _securePurchaseTokenKey, value: token);
  }

  Future<String> getPurchaseToken() async {
    // Try secure storage first, fall back to SharedPreferences for migration
    String? secureToken = await _secureStorage.read(key: _securePurchaseTokenKey);
    if (secureToken != null) return secureToken;

    // Migration: read from old location
    final prefs = await SharedPreferences.getInstance();
    String? oldToken = prefs.getString(purchaseToken);
    if (oldToken != null && oldToken.isNotEmpty) {
      await _secureStorage.write(key: _securePurchaseTokenKey, value: oldToken);
      await prefs.remove(purchaseToken);
    }
    return oldToken ?? '';
  }
  // EOC: Fix for GitHub Issue #29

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

  // BOC: Fix for GitHub Issue #29 - Use secure storage for password hash
  // UPDATED: Fix for GitHub Issue #21 - Use bcrypt instead of MD5
  // BY: Claude Code on 29-12-2025
  Future<void> setAdminPassword(String passwordValue) async {
    String hashedPassword = PasswordHelper.hashPassword(passwordValue);
    await _secureStorage.write(key: _securePasswordKey, value: hashedPassword);
  }

  Future<String> getAdminPassword() async {
    // Try secure storage first, fall back to SharedPreferences for migration
    String? securePassword = await _secureStorage.read(key: _securePasswordKey);
    if (securePassword != null) return securePassword;

    // Migration: read from old location
    final prefs = await SharedPreferences.getInstance();
    String? oldPassword = prefs.getString(password);
    if (oldPassword != null && oldPassword.isNotEmpty) {
      await _secureStorage.write(key: _securePasswordKey, value: oldPassword);
      await prefs.remove(password);
    }
    return oldPassword ?? '';
  }
  // EOC: Fix for GitHub Issue #29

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

  // BOC: Fix for GitHub Issue #29 - Clear secure storage as well
  // BY: Claude Code on 29-12-2025
  Future<void> clearAll() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    // Also clear secure storage
    await _secureStorage.deleteAll();
  }
  // EOC: Fix for GitHub Issue #29

}
/// EOC: Local Shared Preferences
