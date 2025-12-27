import 'package:flutter/material.dart';

import '../../common/common_methods.dart';
import '../../database/database_helper.dart';

/// BOC: Custom App Bar
/// PURPOSE: This is used to create a custom app bar for the application.
/// BY: Anurag Chauhan ON 23-04-2024
/// TASK ID: 148845
/// [isPreview] is used to check if the user is in preview mode or not.
/// [sheetName] is the name of the sheet.
/// [sheetId] is the id of the sheet.
/// [togglePreview] is used to toggle between preview and edit mode.
/// [kAppType] is the type of the application.
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isPreview;
  final String sheetName;
  final String sheetId;
  final VoidCallback togglePreview;
  final String kAppType;

  CustomAppBar({
    required this.isPreview,
    required this.sheetName,
    required this.sheetId,
    required this.togglePreview,
    required this.kAppType,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isPreview ? 'Preview Sheet' : 'Enter Data to Sheet'),
          Text(
            sheetName,
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
      actions: [
        if (sheetName.isNotEmpty)
          IconButton(
            icon: isPreview ? Icon(Icons.edit) : Icon(Icons.preview_sharp),
            onPressed: togglePreview,
          ),
        PopupMenuButton(
          itemBuilder: (BuildContext context) => <PopupMenuEntry>[
            PopupMenuItem(
              child: Text('Export EXCEL'),
              value: 'Export EXCEL',
              onTap: () async {
                try {
                  final db = (await DatabaseHelper().database)!;
                  await exportFile(db, context, sheetName, sheetId.toString(), true, kAppType, 'xlsx');
                } catch (e, stackTrace) {
                  print('Error exporting XLSX file: $e');
                  print('Stack Trace: $stackTrace');
                }
              },
            ),
            PopupMenuItem(
              child: Text('Export CSV'),
              value: 'Export CSV',
              onTap: () async {
                try {
                  final db = (await DatabaseHelper().database)!;
                  await exportFile(db, context, sheetName, sheetId.toString(), true, kAppType, 'csv');
                } catch (e) {
                  print('Error exporting CSV file: $e');
                }
              },
            ),
            // PopupMenuItem(
            //   child: Text('Export XML'),
            //   value: 'Export XML',
            //   onTap: () async {
            //     try {
            //       final db = (await DatabaseHelper().database)!;
            //       await exportFile(db, context, sheetName, sheetId.toString(), true, kAppType, 'xml');
            //     } catch (e) {
            //       print('Error exporting XML file: $e');
            //     }
            //   },
            // ),
            PopupMenuItem(
              child: Text('Email EXCEL'),
              value: 'Email EXCEL',
              onTap: () async {
                try {
                  final db = (await DatabaseHelper().database)!;
                  final filePath = await createDataToExportXLSX(sheetId, sheetName, db, kAppType);
                  await sendEmailWithAttachment("Regarding EXCEL", "Hi there, please find the attachment", filePath);
                } catch (e) {
                  print('Error exporting XLSX file: $e');
                }
              },
            ),
            PopupMenuItem(
              child: Text('Email CSV'),
              value: 'Email CSV',
              onTap: () async {
                try {
                  final db = (await DatabaseHelper().database)!;
                  final filePath = await createDataToExportCSV(sheetId, sheetName, db, kAppType);
                  await sendEmailWithAttachment("Regarding CSV", "Hi there, please find the attachment", filePath);
                } catch (e) {
                  print('Error exporting CSV file: $e');
                }
              },
            ),
            // PopupMenuItem(
            //   child: Text('Email XML'),
            //   value: 'Email XML',
            //   onTap: () async {
            //     try {
            //       final db = (await DatabaseHelper().database)!;
            //       final filePath = await createDataToExportXML(sheetId, sheetName, db, kAppType);
            //       await sendEmailWithAttachment("Regarding XML", "Hi there, please find the attachment", filePath);
            //     } catch (e) {
            //       print('Error exporting XML file: $e');
            //     }
            //   },
            // ),
          ],
        ),
      ],
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight);
}
