import 'dart:convert';
import 'dart:developer';

import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/helper/local_shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import '../model/enterprise/user.dart';

/// BOC: Users Provider
/// PURPOSE: This provider is used to fetch the list of Users created by the user.
/// BY: Anurag Chauhan ON 23-04-2024
/// TASK ID: 148845
class UsersProvider with ChangeNotifier {
  late DatabaseReference _dbRefUsers;
  late DatabaseReference _dbEnterpriseUsersMap;
  String _enterpriseFirebaseId = '';
  List<User> _users = [];

  List<User> get users => _users;

  UsersProvider();


  Future<void> getUsers() async {
    _enterpriseFirebaseId = await LocalSharedPreference().getFirebaseEnterpriseId();
    try {
      _dbRefUsers = FirebaseDatabase.instance.ref().child('users').child(_enterpriseFirebaseId);
      _dbEnterpriseUsersMap = FirebaseDatabase.instance.ref().child('enterprise_users_map');
      _users = [];
      final data = await _dbRefUsers.get();
      final userMap =jsonEncode(data.value);
      log(userMap);
      final json = jsonDecode(userMap);
      log(json.toString());
      json.forEach((key, value) {
        final user = User.fromMap(value);
        if(user.userType.toLowerCase() != 'admin')
        _users.add(user);
      });
    } catch (e, stackTrace) {
      print('Error: $e');
      Sentry.captureException(e, stackTrace: stackTrace);
    }
  }

  Future<void> addUser(User user) async {
    await _dbRefUsers.child(encodeEmail(user.emailId)).set(user.toMap());
    await _dbEnterpriseUsersMap.child(encodeEmail(user.emailId)).set(user.toMap());
    notifyListeners();
  }

  Future<void> deleteUser(User user) async {
    await _dbRefUsers.child(encodeEmail(user.emailId)).remove();
    notifyListeners();
  }

  Future<void> updateUser(User user) async {
    await _dbRefUsers.child(user.emailId).update(user.toMap());
    notifyListeners();
  }
}
