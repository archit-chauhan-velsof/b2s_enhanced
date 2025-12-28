TEST FIREBASE CONFIGURATION
===========================

Place your TEST google-services.json file in this directory.

Steps:
1. Create a new Firebase project for testing (e.g., barcodetosheet-test)
2. Go to Firebase Console: https://console.firebase.google.com
3. Select your TEST project
4. Add an Android app with package name: com.vel.barcodetosheet.test
   (Note: .test suffix is added automatically by the flavor)
5. Download google-services.json
6. Copy it to this directory

Build command:
  flutter run --flavor testEnv
  flutter build apk --flavor testEnv

Note: The test app will have a different package name (com.vel.barcodetosheet.test)
so you can install both production and test versions on the same device.
