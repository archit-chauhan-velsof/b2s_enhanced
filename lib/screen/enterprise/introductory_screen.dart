import 'package:flutter/material.dart';

import '../../database/database_helper.dart';
import '../../database/table_enterprises.dart';
import '../../model/enterprise_login.dart';
import '../common/widgets.dart';
import 'enterprise_setup.dart';
import 'login.dart';

/// BOC: Enterprise Introductory Screen
/// PURPOSE: This screen will show the introductory screen for the enterprise.
/// BY: Anurag Chauhan ON 16-05-2024
/// PM ID: 148845
class EnterpriseIntroductoryScreen extends StatefulWidget {
  static const route = 'enterprise_introductory_screen';
  const EnterpriseIntroductoryScreen({super.key});

  @override
  State<EnterpriseIntroductoryScreen> createState() => _EnterpriseIntroductoryScreenState();
}

class _EnterpriseIntroductoryScreenState extends State<EnterpriseIntroductoryScreen> {
  List<EnterpriseLogin> _enterpriseLogins = [];

  initState() {
    super.initState();
    _fetchLoggedInEnterprises();
  }

  Future<void> _fetchLoggedInEnterprises() async {
    final db = (await DatabaseHelper().database)!;
    _enterpriseLogins = await TableEnterprises().getAllLoggedInEnterprises(db);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20),
      color: Colors.white,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_enterpriseLogins.isEmpty)
            Icon(
              Icons.business,
              size: 300,
              color: Theme.of(context).primaryColor,
            ),
          if (_enterpriseLogins.isEmpty)
            Text(
              'You have not logged into any enterprise on this device.',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          if (_enterpriseLogins.isNotEmpty)
            Text(
              'Choose an Enterprise to login.',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          SizedBox(height: 20),
          if (_enterpriseLogins.isNotEmpty)
            Expanded(
                child: SingleChildScrollView(
              child: Column(
                children: [
                  for (var enterprise in _enterpriseLogins) _loggedInEnterpriseCard(enterprise, context, () async {
                    final db = (await DatabaseHelper().database)!;
                    await TableEnterprises().deleteAllRecordsOfSheet(db, enterprise.emailId, enterprise.enterpriseId);
                    await _fetchLoggedInEnterprises();
                  }),
                ],
              ),
            )),
          SizedBox(height: 20),
          CustomButton(
            icon: Icons.business,
            text: 'Register an Enterprise',
            onTap: () {
              Navigator.of(context).pushNamed(EnterpriseSetup.route);
            },
          ),
          SizedBox(height: 20),
          CustomButton(
            icon: Icons.email,
            text: 'Login to an Enterprise',
            onTap: () {
              Navigator.of(context).pushNamed(LoginScreen.route);
            },
          ),
        ],
      ),
    );
  }
}

Widget _loggedInEnterpriseCard(EnterpriseLogin enterprise, BuildContext context, void Function()? onDelete) {
  return GestureDetector(
    onTap: () {
      Navigator.of(context).pushNamed(LoginScreen.route, arguments: enterprise);
    },
    child: Card(
      child: ListTile(
          leading: Icon(Icons.business, size: 40),
          title: Text(enterprise.enterpriseName),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 5),
              Text(enterprise.enterpriseId, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              SizedBox(height: 5),
              Text(enterprise.emailId),
            ],
          ),
          trailing: IconButton(
            icon: Icon(Icons.close),
            onPressed: onDelete,
          )),
    ),
  );
}
