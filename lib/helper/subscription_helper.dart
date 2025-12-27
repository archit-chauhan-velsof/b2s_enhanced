import 'dart:convert';

import 'package:barcodetosheet/common/common_methods.dart';
import 'package:barcodetosheet/helper/local_shared_preferences.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:http/http.dart' as http;
import 'package:sentry_flutter/sentry_flutter.dart';


/// BOC: Subscription Service
/// PURPOSE: To check the subscription status of the user.
/// BY: Anurag Chauhan ON 20-05-2024
/// PM ID: 148845
class SubscriptionService {

  /// BOC: Check the subscription status of the user.
  /// PURPOSE: To check the subscription status of the user.
  /// BY: Anurag Chauhan ON 20-05-2024
  /// PM ID: 148845
  /// INPUT: None
  /// OUTPUT: Future<bool> - True if user is subscribed, False if user is not subscribed.
  Future<bool> checkSubscription() async {
    const String url = "https://demo.knowband.com/barcodetosheet/verify.php";

    Map<String, String> params = {
      'subscription_platform': 'Android',
      'purchase_token': await LocalSharedPreference().getPurchaseToken(),
      'purchase_sku': await LocalSharedPreference().getPurchaseSku(),
      'request_token': '123456',
    };

    try {
      final response = await http.post(
        Uri.parse(url),
        body: params,
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'app_version_code': '1',
        },
      );

      print('Response: ${response.body}');
      print('params: $params');
      print('url: $url');

      if (response.statusCode == 200) {
        final responseJson = jsonDecode(response.body);
        parseResponse(response.body);
        final status = responseJson['response']['subscription_status'];
        print('status: $status');
        if(status != null && status == 'false') {
          final db = FirebaseDatabase.instance.ref().child('enterprises').child(await LocalSharedPreference().getFirebaseEnterpriseId());
          db.update({'has_subscription': false});
          db.update({'modified_date': getCurrentDateTime()});
          await LocalSharedPreference().setIsSubscribed(false);
          return false;
        } else {
          return true;
        }
      } else {
        return true;
      }
    } catch (e, stackTrace) {
      Sentry.captureException(e, stackTrace: stackTrace);
      return true;
    }
  }

  void parseResponse(String response) {
    // Implement your response parsing logic here
    print('Response: $response');
  }
}
