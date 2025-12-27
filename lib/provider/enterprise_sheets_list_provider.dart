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

  void _listenForSheetChanges(){
    _sheetsDatabase.onChildChanged.listen((event) {
      _enterpriseSheetsList.forEach((element) {
        if(element.id == event.snapshot.key){
          final value = event.snapshot.value;
          final json = jsonEncode(value);
          final data = jsonDecode(json);
          element = EnterpriseSheets.fromMap(data);
        }
      });
      notifyListeners();
    });

    _sheetsDatabase.onChildAdded.listen((event) {
      final value = event.snapshot.value;
      final json = jsonEncode(value);
      final data = jsonDecode(json);
      _enterpriseSheetsList.add(EnterpriseSheets.fromMap(data));
      notifyListeners();
    });

    _sheetsDatabase.onChildRemoved.listen((event) {
      _enterpriseSheetsList.removeWhere((element) => element.id == event.snapshot.key);
      notifyListeners();
    });
  }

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