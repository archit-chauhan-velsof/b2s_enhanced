import 'package:sqflite/sqflite.dart';
import '../model/enterprise_login.dart';

/// BOC: Table Enterprises
/// PURPOSE: To create table for Enterprises.
/// BY: Anurag Chauhan ON 18-04-2024
/// TASK ID: 148845
class TableEnterprises {
  static const String tableName = 'table_enterprise_logged_in';
  static const String colId = '_id';
  static const String colEnterpriseName = 'enterprise_name';
  static const String colEnterpriseId = 'enterprise_id';
  static const String colEmailId = 'email_id';
  static const String colCreatedDate = 'created_date';
  static const String colModifiedDate = 'modified_date';

  Future<int> deleteAllRecords(Database database) async {
    return await database.delete(tableName);
  }

  Future<List<EnterpriseLogin>> getAllLoggedInEnterprises(Database database) async {
    List<EnterpriseLogin> enterpriseLogins = [];
    List<Map<String, dynamic>> results = await database.query(tableName, orderBy: '$colId DESC');

    results.forEach((row) {
      EnterpriseLogin item = EnterpriseLogin(
        id: row[colId],
        enterpriseName: row[colEnterpriseName],
        enterpriseId: row[colEnterpriseId],
        emailId: row[colEmailId],
        createdDate: row[colCreatedDate],
        modifiedDate: row[colModifiedDate],
        subscriptionPlatform: '',
      );
      enterpriseLogins.add(item);
    });

    return enterpriseLogins;
  }

  Future<void> insertEnterpriseLogin(Database database, EnterpriseLogin enterpriseLogin) async {

    // if enterprise is already logged in, then delete the previous record
    await deleteAllRecordsOfSheet(database, enterpriseLogin.emailId, enterpriseLogin.enterpriseId);

    String query = '''
      INSERT INTO $tableName (
        $colEnterpriseName,
        $colEnterpriseId,
        $colEmailId,
        $colCreatedDate,
        $colModifiedDate
      ) VALUES (?, ?, ?, ?, ?)
    ''';
    await database.rawInsert(query, [
      enterpriseLogin.enterpriseName,
      enterpriseLogin.enterpriseId,
      enterpriseLogin.emailId,
      enterpriseLogin.createdDate,
      enterpriseLogin.modifiedDate,
    ]);
  }

  Future<void> deleteAllRecordsOfSheet(Database database, String emailID, String enterpriseId) async {
    await database.delete(tableName, where: '$colEmailId = ? AND $colEnterpriseId = ?', whereArgs: [emailID, enterpriseId]);
  }
}
