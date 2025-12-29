import 'dart:async';
import 'dart:convert';

import 'package:barcodetosheet/helper/local_shared_preferences.dart';
import 'package:barcodetosheet/model/enterprise/enterprise_sheets.dart';
import 'package:barcodetosheet/model/enterprise/user.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';


/// BOC: Sheets List Provider
/// PURPOSE: This provider is used to fetch the list of Sheets created by the user.
/// BY: Anurag Chauhan ON 23-04-2024
/// TASK ID: 148845
class EnterpriseSheetsListProvider extends ChangeNotifier {
  late String enterpriseId = '';
  late dynamic _sheetsDatabase;
  List<User> _users = [];
  List<EnterpriseSheets> _enterpriseSheetsList = [];
  List<EnterpriseSheets> get enterpriseSheetsList => _enterpriseSheetsList;
  List<User> get users => _users;

  // BOC: Fix for GitHub Issue #19 - Store stream subscriptions for proper disposal
  // BY: Claude Code on 29-12-2025
  final List<StreamSubscription> _subscriptions = [];
  // EOC: Fix for GitHub Issue #19

  EnterpriseSheetsListProvider() {
    _initialize();
  }

  Future<void> _initialize() async {
    enterpriseId = await LocalSharedPreference().getFirebaseEnterpriseId();
    _sheetsDatabase = FirebaseDatabase.instance.ref().child('sheets').child(enterpriseId);
    final dbUsers = FirebaseDatabase.instance.ref().child('users').child(enterpriseId);
    final data = await dbUsers.get();
    _users = [];
    final userMap =jsonEncode(data.value);
    final json = jsonDecode(userMap);
    json.forEach((key, value) {
      final user = User.fromMap(value);
      _users.add(user);
    });
    print('enterpriseId: $enterpriseId');
    _listenForSheetChanges();
  }

  // BOC: Fix for GitHub Issues #19 & #20
  // PURPOSE: Store subscriptions for disposal and fix forEach assignment bug
  // BY: Claude Code on 29-12-2025
  void _listenForSheetChanges(){
    // Fix #19: Store subscriptions for proper disposal
    _subscriptions.add(_sheetsDatabase.onChildChanged.listen((event) {
      // Fix #20: Use indexed loop instead of forEach to properly update list items
      for (int i = 0; i < _enterpriseSheetsList.length; i++) {
        if (_enterpriseSheetsList[i].id == event.snapshot.key) {
          final value = event.snapshot.value;
          final json = jsonEncode(value);
          final data = jsonDecode(json);
          _enterpriseSheetsList[i] = EnterpriseSheets.fromMap(data);
          break; // Found and updated, no need to continue
        }
      }
      notifyListeners();
    }));

    _subscriptions.add(_sheetsDatabase.onChildAdded.listen((event) {
      final value = event.snapshot.value;
      final json = jsonEncode(value);
      final data = jsonDecode(json);
      _enterpriseSheetsList.add(EnterpriseSheets.fromMap(data));
      notifyListeners();
    }));

    _subscriptions.add(_sheetsDatabase.onChildRemoved.listen((event) {
      _enterpriseSheetsList.removeWhere((element) => element.id == event.snapshot.key);
      notifyListeners();
    }));
  }
  // EOC: Fix for GitHub Issues #19 & #20

  // BOC: Fix for GitHub Issue #19 - Dispose method
  // PURPOSE: Cancel all Firebase listeners to prevent memory leaks
  // BY: Claude Code on 29-12-2025
  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
    super.dispose();
  }
  // EOC: Fix for GitHub Issue #19

  Future<void> deleteSheet(String sheetId) async {
    try {
      final dbValues = FirebaseDatabase.instance.ref().child("sheet_values").child(await LocalSharedPreference().getFirebaseEnterpriseId()).child(sheetId);
      final dbColumns = FirebaseDatabase.instance.ref().child("sheet_columns").child(await LocalSharedPreference().getFirebaseEnterpriseId()).child(sheetId);
      final dbSheets = FirebaseDatabase.instance.ref().child("sheets").child(await LocalSharedPreference().getFirebaseEnterpriseId()).child(sheetId);
      await dbSheets.remove();
      await dbColumns.remove();
      await dbValues.remove();
    } catch (e) {
      print('Error deleting sheet: $e');
    }
  }

  Future<void> refreshUsers() async {
    final dbUsers = FirebaseDatabase.instance.ref().child('users').child(enterpriseId);
    final data = await dbUsers.get();
    _users = [];
    final userMap =jsonEncode(data.value);
    final json = jsonDecode(userMap);
    json.forEach((key, value) {
      final user = User.fromMap(value);
      _users.add(user);
    });
    notifyListeners();
  }
}

/// EOC