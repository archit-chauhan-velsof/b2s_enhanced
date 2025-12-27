import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:open_file/open_file.dart';

/// BOC: Notification Helper
/// PURPOSE: This is used to show the Notification to the User.
/// BY: Anurag Chauhan ON 24-04-2024
/// TASK ID: 148845
class NotificationHelper {
  static FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  static void showNotification(
      BuildContext context, String filePath, String fileType) async {
    try {
      FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

      final status = await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      print('Notification Permission Status: $status');
    } catch (e) {
      // ignore: avoid_print
      print('Error: $e');
    }

    final AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');
    final InitializationSettings initializationSettings =
    InitializationSettings(android: initializationSettingsAndroid);


    await flutterLocalNotificationsPlugin.initialize(initializationSettings,
        onDidReceiveNotificationResponse: (notificationResponse) async {
          await notificationTapBackground(notificationResponse);
        });

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
    AndroidNotificationDetails('CHANNEL_ID_01', 'CHANNEL_NAME',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        enableVibration: true,
        playSound: true,
        color: Colors.red,);

    const NotificationDetails platformChannelSpecifics =
    NotificationDetails(android: androidPlatformChannelSpecifics);

    await flutterLocalNotificationsPlugin.show(
        0, 'Export Completed', filePath, platformChannelSpecifics,
        payload: filePath);
  }

  @pragma('vm:entry-point')
  static Future<void> notificationTapBackground(NotificationResponse notificationResponse) async {
    if (notificationResponse.payload != null) {
      String filePath = notificationResponse.payload!;
      try {
        await OpenFile.open(filePath);
      } catch (e) {
        print('Error opening file: $e');
      }
    } else {
      print('Payload is null.');
    }
  }
}
/// EOC