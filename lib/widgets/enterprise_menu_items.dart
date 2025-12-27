import 'package:flutter/material.dart';
import '../screen/enterprise/change_password_screen.dart';

/// BOC: Enterprise Menu Items
/// PURPOSE: To display enterprise-specific menu items
/// BY: Anurag Chauhan ON 24-04-2024
/// TASK ID: 148845
class EnterpriseMenuItems extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(Icons.lock_outline),
      title: Text('Change Password'),
      onTap: () {
        Navigator.pushNamed(context, ChangePasswordScreen.route);
      },
    );
  }
}

/// EOC 