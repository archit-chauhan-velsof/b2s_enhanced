PRODUCTION FIREBASE CONFIGURATION
=================================

Place your PRODUCTION google-services.json file in this directory.

Steps:
1. Go to Firebase Console: https://console.firebase.google.com
2. Select your PRODUCTION project (barcodetosheet or similar)
3. Click the gear icon → Project settings
4. Under "Your apps", find your Android app
5. Download google-services.json
6. Copy it to this directory

Build command:
  flutter run --flavor production
  flutter build apk --flavor production
