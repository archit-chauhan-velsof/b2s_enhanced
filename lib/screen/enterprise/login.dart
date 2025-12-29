import 'dart:developer';

import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/database/database_helper.dart';
import 'package:barcodetosheet/database/table_enterprises.dart';
import 'package:barcodetosheet/helper/firebase_session_helper.dart';
import 'package:barcodetosheet/helper/local_shared_preferences.dart';
// BOC: Fix for GitHub Issue #21 - bcrypt password migration
import 'package:barcodetosheet/helper/password_helper.dart';
// EOC: Fix for GitHub Issue #21
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../../model/enterprise_login.dart';
import '../home/home_screen.dart';
import 'forgot_password_screen.dart';

/// BOC: Login Screen
/// PURPOSE: This screen will show the login screen for the enterprise.
/// BY: Anurag Chauhan ON 29-05-2024
/// PM ID: 148845
class LoginScreen extends StatefulWidget {
  static const route = 'login_screen';
  final EnterpriseLogin? enterpriseLogin;

  LoginScreen({this.enterpriseLogin});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _enterpriseIdController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  initState() {
    super.initState();
    if (widget.enterpriseLogin != null) {
      _enterpriseIdController.text = widget.enterpriseLogin!.enterpriseId;
      _emailController.text = widget.enterpriseLogin!.emailId;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).primaryColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(height: 100),
            Center(
              child: Text(
                'Login to your enterprise', // Replace with your localized string
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Stack(
              children: [
                Positioned(
                  child: Card(
                    margin: EdgeInsets.symmetric(horizontal: 30, vertical: 70),
                    color: Colors.white,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Icon(Icons.person, size: 100, color: Theme.of(context).primaryColor,),
                            _buildTextField(
                              controller: _enterpriseIdController,
                              hintText: 'Unique Enterprise ID',
                              icon: Icons.business,
                              validator: (value) {
                                if (value!.isEmpty) {
                                  return 'Please enter your enterprise ID'; // Replace with your localized string
                                }
                                return null;
                              },
                            ),
                            SizedBox(height: 16),
                            _buildTextField(
                              controller: _emailController,
                              hintText: 'Email',
                              icon: Icons.email,
                              inputType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                if (value!.isEmpty) {
                                  return 'Please enter your email'; // Replace with your localized string
                                }
                                if (RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value) == false) {
                                  return 'Please enter a valid email'; // Replace with your localized string
                                }
                                return null;
                              },
                            ),
                            SizedBox(height: 16),
                            _buildTextField(
                              controller: _passwordController,
                              hintText: 'Password',
                              icon: Icons.lock,
                              isPassword: true,
                              textInputAction: TextInputAction.done,
                              validator: (value) {
                                if (value!.isEmpty) {
                                  return 'Please enter your password'; // Replace with your localized string
                                }
                                // if (value.length < 6) {
                                //   return 'Password must be at least 6 characters'; // Replace with your localized string
                                // }
                                return null;
                              },
                            ),
                            SizedBox(height: 22),
                            ElevatedButton(
                              onPressed: () => _performLogin(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).primaryColor,
                                padding: EdgeInsets.all(16),
                                textStyle: TextStyle(fontSize: 18),
                              ),
                              child: Text(
                                'Login',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                            // BOC: Forgot Password Link - Added by Claude Code on 28-12-2025
                            SizedBox(height: 16),
                            Center(
                              child: TextButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const ForgotPasswordScreen(),
                                    ),
                                  );
                                },
                                child: Text(
                                  'Forgot Password?',
                                  style: TextStyle(
                                    color: Theme.of(context).primaryColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                            // EOC: Forgot Password Link
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    TextInputType inputType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.done,
    bool isPassword = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hintText, // Replace with your localized string
        prefixIcon: Icon(icon),
      ),
      keyboardType: inputType,
      textInputAction: textInputAction,
      obscureText: isPassword,
      validator: validator,
    );
  }

  Future<void> _performLogin(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;

    showLoadingDialog(context, 'Authenticating');

    try {
      final enterprises = FirebaseDatabase.instance.ref().child('enterprises');
      final enterpriseSnapshot = await enterprises.orderByChild('unique_enterprise_id').equalTo(_enterpriseIdController.text.trim()).once();

      if (!enterpriseSnapshot.snapshot.exists) {
        showSnackBar(context, 'Enterprise not found');
        Navigator.pop(context);
        return;
      }

      final enterpriseData = enterpriseSnapshot.snapshot.value as Map;
      final enterpriseDetails = enterpriseData.values.first;
      final enterpriseId = enterpriseData.keys.first;

      LocalSharedPreference().setPurchaseToken(enterpriseDetails['purchase_token']);

      final users = FirebaseDatabase.instance.ref().child('users').child(enterpriseId);
      final userSnapshot = await users.once();

      if (!userSnapshot.snapshot.exists) {
        Navigator.pop(context);
        showSnackBar(context, 'User not found');
        return;
      }

      final usersData = userSnapshot.snapshot.value as Map;

      // BOC: Fix for GitHub Issue #21 - Use bcrypt with lazy migration
      // BY: Claude Code on 29-12-2025
      // Find user by email first, then verify password separately
      Map<dynamic, dynamic>? foundUser;
      String? foundUserKey;

      for (var entry in usersData.entries) {
        if (entry.value['email_id'] == _emailController.text.trim()) {
          foundUser = entry.value;
          foundUserKey = entry.key;
          break;
        }
      }

      if (foundUser == null) {
        Navigator.pop(context);
        showSnackBar(context, 'Invalid email or password');
        return;
      }

      // Verify password using PasswordHelper (supports both MD5 and bcrypt)
      final storedHash = foundUser['password'] ?? '';
      final verificationResult = PasswordHelper.verifyPassword(
        _passwordController.text.trim(),
        storedHash,
      );

      if (!verificationResult.isValid) {
        Navigator.pop(context);
        showSnackBar(context, 'Invalid email or password');
        return;
      }

      // Lazy migration: If password was MD5, upgrade to bcrypt in Firebase
      if (verificationResult.needsMigration && verificationResult.newHash != null) {
        try {
          await users.child(foundUserKey!).update({
            'password': verificationResult.newHash,
            'modified_date': getCurrentDateTime(),
          });
          log('Password migrated to bcrypt for user: ${_emailController.text.trim()}');
        } catch (e) {
          // Don't fail login if migration fails, just log it
          log('Password migration failed: $e');
          Sentry.captureMessage('Password migration failed for user', level: SentryLevel.warning);
        }
      }

      final user = foundUser;
      // EOC: Fix for GitHub Issue #21
      LocalSharedPreference().setFirebaseEnterpriseId(enterpriseId);
      LocalSharedPreference().setIsLoggedIn(true);
      LocalSharedPreference().setEmailId(_emailController.text.trim());
      LocalSharedPreference().setUserType(user['user_type']);
      LocalSharedPreference().setUserName(user['user_name']);
      LocalSharedPreference().setEnterpriseName(enterpriseDetails['enterprise_name']);
      LocalSharedPreference().setEnterpriseUniqueId(enterpriseDetails['unique_enterprise_id']);
      LocalSharedPreference().setIsSubscribed(enterpriseDetails['has_subscription'] ?? false);
      LocalSharedPreference().setNoOfUsers(enterpriseDetails['number_of_users'] ?? 0);
      LocalSharedPreference().setPurchaseSku(enterpriseDetails['purchase_sku'] ?? '');

      // BOC: Create Firebase session for security rules (Phase 2)
      // Links anonymous auth UID to this enterprise for access control
      // BY: Claude Code on 28-12-2025
      await FirebaseSessionHelper().createSession(
        enterpriseId: enterpriseId,
        email: _emailController.text.trim(),
        userType: user['user_type'] ?? 'Normal',
      );
      // EOC: Create Firebase session

      final db = (await DatabaseHelper().database)!;
      final enterpriseLogin = EnterpriseLogin(
        id: 1,
        enterpriseId: enterpriseDetails['unique_enterprise_id'],
        enterpriseName: enterpriseDetails['enterprise_name'],
        emailId: _emailController.text.trim(),
        subscriptionPlatform: enterpriseDetails['subscription_platform'],
        createdDate: enterpriseDetails['created_date'],
        modifiedDate: enterpriseDetails['modified_date'],
      );
      await TableEnterprises().insertEnterpriseLogin(db, enterpriseLogin);
      showSnackBar(context, 'Login successful');
    } catch (error, stackTrace) {
      Navigator.pop(context);
      showSnackBar(context, 'An error occurred. Please try again.');
      log('Login error: $error');
      Sentry.captureException(error, stackTrace: stackTrace);
    } finally {
      if(await LocalSharedPreference().getIsLoggedIn()) {
        Navigator.pop(context);
        Navigator.of(context).pushNamedAndRemoveUntil(HomeScreen.route, (route) => false, arguments: 2);
      }
    }
  }
}
