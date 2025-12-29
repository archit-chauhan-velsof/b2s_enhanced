import 'dart:io' show Platform;
import 'package:barcodetosheet/helper/local_shared_preferences.dart';
// BOC: Fix for GitHub Issue #21 - bcrypt password hashing
import 'package:barcodetosheet/helper/password_helper.dart';
// EOC: Fix for GitHub Issue #21
import 'package:barcodetosheet/provider/enterprise_sheets_list_provider.dart';
import 'package:barcodetosheet/screen/common/widgets.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../common/common_methods.dart';
import '../../model/enterprise/user.dart';
import '../../provider/user_provider.dart';

/// BOC: Add Users
/// PURPOSE: This screen will allow the user to add users to the enterprise.
/// BY: Anurag Chauhan ON 03-06-2024
/// PM ID: 148845
/// [formKey] is the form key to validate the form fields.
/// [onUsersChanged] is the callback function to notify the parent screen about the changes in the users list.
class AddUsers extends StatefulWidget {
  static const route = 'add_users';
  final GlobalKey<FormState>? formKey;
  final Function(List<User>)? onUsersChanged;

  AddUsers({this.formKey, this.onUsersChanged});

  @override
  State<AddUsers> createState() => _AddUsersState();
}

class _AddUsersState extends State<AddUsers> {
  GlobalKey<FormState>? _formKey;
  Function(List<User>)? _onUsersChanged;
  List<User> _users = [];
  List<TextEditingController> _userNameControllers = [];
  List<TextEditingController> _emailControllers = [];
  List<TextEditingController> _passwordControllers = [];
  List<bool> _isObscure = [];
  List<bool> _isEditable = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _formKey = widget.formKey ?? GlobalKey<FormState>();
    _onUsersChanged = widget.onUsersChanged ?? ((_) {});
    _initializeData();
  }

  Future<void> _initializeData() async {
    setState(() {
      _isLoading = true;
    });
    final usersProvider = Provider.of<UsersProvider>(context, listen: false);
    if (usersProvider.users.isEmpty && await LocalSharedPreference().getIsLoggedIn()) {
      await usersProvider.getUsers();
    }
    final users = usersProvider.users;
    if (users.isEmpty) {
      _addUserFields();
    } else {
      _setupExistingUsers(users);
    }
    setState(() {
      _isLoading = false;
    });
  }

  void _setupExistingUsers(List<User> users) {
    final userNameControllers = users.map((e) => TextEditingController(text: e.userName)).toList();
    final emailControllers = users.map((e) => TextEditingController(text: e.emailId)).toList();
    final passwordControllers = users.map((e) => TextEditingController()).toList();
    final isObscure = List.generate(users.length, (index) => true);
    final isEditable = List.generate(users.length, (index) => false);

    setState(() {
      _users = users;
      _userNameControllers = userNameControllers;
      _emailControllers = emailControllers;
      _passwordControllers = passwordControllers;
      _isObscure = isObscure;
      _isEditable = isEditable;
    });

    _addListeners();
    _onUsersChanged!(_users);
  }

  void _addListeners() {
    for (int i = 0; i < _users.length; i++) {
      _userNameControllers[i].addListener(() => _updateUserName(i));
      _emailControllers[i].addListener(() => _updateEmail(i));
      _passwordControllers[i].addListener(() => _updatePassword(i));
    }
  }

  void _updateUserName(int index) {
    _users[index].userName = _userNameControllers[index].text;
    _onUsersChanged!(_users);
  }

  void _updateEmail(int index) {
    _users[index].emailId = _emailControllers[index].text;
    _onUsersChanged!(_users);
  }

  void _updatePassword(int index) {
    _users[index].password = _passwordControllers[index].text;
    _onUsersChanged!(_users);
  }

  Future<void> _addUserFields() async {
    if (_users.length >= await LocalSharedPreference().getNoOfUsers()) {
      showSnackBar(context, 'You have reached the maximum number of users allowed in your subscription.');
      return;
    }

    setState(() {
      _users.add(User());
      _userNameControllers.add(TextEditingController());
      _emailControllers.add(TextEditingController());
      _passwordControllers.add(TextEditingController());
      _isObscure.add(true);
      _isEditable.add(true);
    });

    _addListeners();
    _onUsersChanged!(_users);
  }

  void _removeUserFields(int index) {
    setState(() {
      _users.removeAt(index);
      _userNameControllers.removeAt(index);
      _emailControllers.removeAt(index);
      _passwordControllers.removeAt(index);
      _isObscure.removeAt(index);
      _isEditable.removeAt(index);
    });
    _onUsersChanged!(_users);
  }

  Future<bool> _registerUsers(List<User> users) async {
    String enterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
    final dbRefMapUserEnterprise = FirebaseDatabase.instance.ref().child('enterprise_users_map');
    final dbRefUsers = FirebaseDatabase.instance.ref().child('users').child(enterpriseId);
    String currentDateTime = getCurrentDateTime();

    try {
      for (var user in users) {
        String encodedEmail = encodeEmail(user.emailId);
        final userSnapshot = await dbRefUsers.child(encodedEmail).get();
        if (userSnapshot.exists) {
          await _updateExistingUser(user, dbRefUsers, encodedEmail, currentDateTime);
        } else {
          await _addNewUser(user, dbRefUsers, dbRefMapUserEnterprise, encodedEmail, currentDateTime);
        }
      }
    } catch (e, stackTrace) {
      print(stackTrace);
      print(e);
      return false;
    }
    return true;
  }

  Future<void> _updateExistingUser(User user, DatabaseReference dbRefUsers, String encodedEmail, String currentDateTime) async {
    // BOC: Fix for GitHub Issue #21 - Use bcrypt for password updates
    // BY: Claude Code on 29-12-2025
    // If password is already a hash (bcrypt 60 chars or MD5 32 chars), don't re-hash
    // Otherwise, hash the new password with bcrypt
    String hashedPassword;
    if (user.password.length == 60 && PasswordHelper.isBcryptHash(user.password)) {
      hashedPassword = user.password; // Already bcrypt hash
    } else if (user.password.length == 32) {
      hashedPassword = user.password; // Already MD5 hash (will be migrated on next login)
    } else {
      hashedPassword = PasswordHelper.hashPassword(user.password); // New password - use bcrypt
    }
    // EOC: Fix for GitHub Issue #21
    final updates = {
      'user_name': user.userName,
      'modified_date': currentDateTime,
    };
    if(user.password.isNotEmpty) updates['password'] = hashedPassword;
    // BOC: Fix for GitHub Issue #31 - Remove sensitive data logging
    // print(updates); // REMOVED - was logging password hash
    // EOC: Fix for GitHub Issue #31
    await dbRefUsers.child(encodedEmail).update(updates);
  }

  Future<void> _addNewUser(User user, DatabaseReference dbRefUsers, DatabaseReference dbRefMapUserEnterprise, String encodedEmail, String currentDateTime) async {
    // BOC: Fix for GitHub Issue #21 - Use bcrypt instead of MD5
    // BY: Claude Code on 29-12-2025
    String hashedPassword = PasswordHelper.hashPassword(user.password);
    // EOC: Fix for GitHub Issue #21

    final userMap = {
      'created_date': currentDateTime,
      'email_id': user.emailId,
      'id': encodedEmail,
      'modified_date': currentDateTime,
      'password': hashedPassword,
      'user_name': user.userName,
      'user_type': 'Normal',
      'enterprise_id': await LocalSharedPreference().getFirebaseEnterpriseId(),
      'enterprise_name': await LocalSharedPreference().getEnterpriseName(),
    };
    // BOC: Fix for GitHub Issue #31 - Remove sensitive data logging
    // print(userMap); // REMOVED - was logging password hash
    // EOC: Fix for GitHub Issue #31

    await dbRefUsers.child(encodedEmail).set(userMap);

    final enterpriseUsersMapId = dbRefMapUserEnterprise.push().key;
    final mapUserEnterprise = {
      'created_date': currentDateTime,
      'enterprise_name': await LocalSharedPreference().getEnterpriseName(),
      'has_subscription': true,
      'id': enterpriseUsersMapId,
      'modified_date': currentDateTime,
      'number_of_users': await LocalSharedPreference().getNoOfUsers(),
      'owner_id': await LocalSharedPreference().getAdminEmail(),
      'owner_name': await LocalSharedPreference().getAdminName(),
      'purchase_sku': await LocalSharedPreference().getPurchaseSku(),
      'purchase_token': await LocalSharedPreference().getPurchaseToken(),
      'subscription_expiry_date': "",
      'subscription_platform': Platform.operatingSystem == 'android' ? 'Android' : 'iOS',
      'unique_enterprise_id': await LocalSharedPreference().getEnterpriseUniqueId(),
    };

    await dbRefMapUserEnterprise.child(encodedEmail).push().set(mapUserEnterprise);
    Provider.of<EnterpriseSheetsListProvider>(context, listen: false).refreshUsers();
  }

  void showEditDetailsDialog(int i) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Edit User'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _userNameControllers[i],
                decoration: InputDecoration(
                  labelText: 'User Name',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter user name';
                  }
                  if (_users.any((element) => element.userName == value) && _users.indexWhere((element) => element.userName == value) != i) {
                    return 'User name already exists';
                  }
                  return null;
                },
              ),
              SizedBox(height: 8.0),
              TextFormField(
                controller: _emailControllers[i],
                enabled: false,
                decoration: InputDecoration(
                  labelText: 'Email',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter email';
                  }
                  if (RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value) == false) {
                    return 'Please enter valid email';
                  }
                  if (_users.any((element) => element.emailId == value) && _users.indexWhere((element) => element.emailId == value) != i) {
                    return 'Email already exists';
                  }
                  return null;
                }
              ),
              SizedBox(height: 8.0),
              TextFormField(
                controller: _passwordControllers[i],
                decoration: InputDecoration(
                  labelText: 'Password',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter password';
                  }
                  if (value.length < 6) {
                    return 'Password must be at least 6 characters long';
                  }
                  return null;
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('Cancel'),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10.0),
              child: ElevatedButton(
                onPressed: () {
                  if (_formKey!.currentState!.validate()) {
                    _formKey!.currentState!.save();
                  }
                  Navigator.of(context).pop();
                },
                child: Text('Save'),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    for (final controller in _userNameControllers) {
      controller.dispose();
    }
    for (final controller in _emailControllers) {
      controller.dispose();
    }
    for (final controller in _passwordControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (_formKey != null) {
          if (_formKey!.currentState!.validate()) {
            _formKey!.currentState!.save();
          } else {
            return Future.value(false);
          }
        }
        return Future.value(true);
      },
      child: Scaffold(
        appBar: widget.formKey != null
            ? null
            : AppBar(
          title: Text('Manage Users'),
          actions: [
            IconButton(
              onPressed: () async {
                if (_formKey!.currentState!.validate()) {
                  _formKey!.currentState!.save();
                  await _registerUsers(_users);
                  Navigator.of(context).pop();
                }
              },
              icon: Icon(Icons.save),
            ),
          ],
        ),
        body: _isLoading
            ? showProgressIndicator('Fetching Users...')
            : Consumer<UsersProvider>(
          builder: (context, provider, child) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'The users added here will have access to the sheet created for the enterprise.',
                    style: TextStyle(fontSize: 16.0),
                  ),
                  SizedBox(height: 16.0),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        for (int i = 0; i < _users.length; i++)
                          Card(
                            margin: EdgeInsets.symmetric(vertical: 8.0),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          if (_isEditable[i]) {
                                            _removeUserFields(i);
                                          } else {
                                            showEditDetailsDialog(i);
                                          }
                                        },
                                        child: Icon(
                                          !_isEditable[i] ? Icons.edit : Icons.delete,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      SizedBox(width: 10,),
                                      if(!_isEditable[i])
                                        GestureDetector(
                                          onTap: () async {
                                            final result = await showConfirmationDialog(context, 'Do you really want to delete ${_users[i].userName} user?');
                                            print(result);
                                            if(result == true){
                                              await Provider.of<UsersProvider>(context, listen: false).deleteUser(_users[i]);
                                              await Provider.of<EnterpriseSheetsListProvider>(context, listen: false).refreshUsers();
                                              _removeUserFields(i);
                                            }
                                          },
                                          child: Icon(
                                            Icons.delete,
                                            color: Colors.grey,
                                          ),
                                        ),
                                    ],
                                  ),
                                  TextFormField(
                                    controller: _userNameControllers[i],
                                    enabled: _isEditable[i],
                                    decoration: InputDecoration(
                                      labelText: 'User Name',
                                      contentPadding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Please enter user name';
                                      }
                                      if (_users.any((element) => element.userName == value) &&
                                          _users.indexWhere((element) => element.userName == value) != i) {
                                        return 'User name already exists';
                                      }
                                      return null;
                                    },
                                  ),
                                  SizedBox(height: 8.0),
                                  TextFormField(
                                    controller: _emailControllers[i],
                                    enabled: _isEditable[i],
                                    decoration: InputDecoration(
                                      labelText: 'Email',
                                      contentPadding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Please enter email';
                                      }
                                      if (RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value) == false) {
                                        return 'Please enter valid email';
                                      }
                                      if (_users.any((element) => element.emailId == value) &&
                                          _users.indexWhere((element) => element.emailId == value) != i) {
                                        return 'Email already exists';
                                      }
                                      return null;
                                    },
                                  ),
                                  SizedBox(height: 8.0),
                                  if (_isEditable[i])
                                    TextFormField(
                                      controller: _passwordControllers[i],
                                      decoration: InputDecoration(
                                        labelText: 'Password',
                                        contentPadding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                                        suffixIcon: IconButton(
                                          icon: Icon(_isObscure[i] ? Icons.visibility : Icons.visibility_off),
                                          onPressed: () {
                                            setState(() {
                                              _isObscure[i] = !_isObscure[i];
                                            });
                                          },
                                        ),
                                      ),
                                      obscureText: _isObscure[i],
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Please enter password';
                                        }
                                        return null;
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton(
                            onPressed: _addUserFields,
                            child: Text('Add More'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
