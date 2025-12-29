# Barcode to Sheet - Enhanced (b2s_enhanced)

## Project Overview
Flutter mobile app for creating custom forms and scanning barcodes into those forms. Supports three subscription tiers: Standard, Pro+, and Enterprise.

## Build Commands
```bash
# Run app (debug)
flutter run

# Build Android APK
flutter build apk --release

# Build iOS
flutter build ios --release

# Run tests
flutter test
```

## Architecture

### Subscription Tiers
1. **Standard**: Basic barcode scanning with SQLite storage
2. **Pro+**: Custom inventory sheets, calculated fields, Syncfusion DataGrid
3. **Enterprise**: Firebase RTDB sync, multi-user collaboration, admin management

### Key Integrations
- **RevenueCat**: In-app purchases and subscriptions
- **Firebase RTDB**: Enterprise tier data synchronization
- **Sentry**: Error tracking and monitoring
- **Syncfusion**: DataGrid for Pro+/Enterprise tiers
- **Google Sheets API**: Export functionality

### Database
- **Local**: SQLite with migration system (currently v7)
- **Enterprise**: Firebase Realtime Database

## Code Conventions
- Use BOC/EOC comments for code blocks with author, date, and task ID
- Example:
```dart
// BOC: Feature Name
// PURPOSE: Description
// BY: Author on DD-MM-YYYY
// Code here
// EOC: Feature Name
```

## Recent Features

### Calculated Fields (Dec 2025)
- Auto-increment/decrement values based on barcode scans
- Database columns: `calculation_rule`, `calculation_dep_column`, `calculation_frequency_column`
- Scanning mode for streamlined data entry

### Password Reset (Dec 2025)
- Firebase Cloud Functions for API (`firebase/functions/`)
- Flutter screens: `forgot_password_screen.dart`, `reset_password_screen.dart`
- Configurable SMTP (Mailgun default, switchable via environment variables)
- Account info recovery (org name, admin name, enterprise ID)

## Firebase Cloud Functions Setup
See `firebase/README.md` for detailed setup instructions.

```bash
cd firebase/functions
npm install
firebase functions:config:set smtp.host="smtp.mailgun.org" smtp.port="587" smtp.user="YOUR_USER" smtp.pass="YOUR_PASS"
firebase deploy --only functions
```

## Key Files
- `lib/routes.dart` - App navigation routes
- `lib/common/common_methods.dart` - Shared utilities (MD5 hash, email encoding)
- `lib/common/api_constants.dart` - Firebase Cloud Functions URLs
- `lib/database/` - SQLite table definitions and migrations
- `lib/screen/enterprise/` - Enterprise tier screens (login, forgot password)
- `lib/screen/pro/` - Pro+ tier screens (inventory sheets, data entry)

## Security Notes

### Password Security
- Passwords hashed with bcrypt (cost factor 10)
- Legacy MD5 passwords auto-migrated to bcrypt on login
- Sensitive data stored in Flutter Secure Storage (encrypted)

### Sensitive Files (Never Commit)
Files in `.gitignore` - never add to version control:
- `google-services.json` - Firebase config
- `client_key.json` - Service account key (NEVER bundle in APK)
- `*.keystore`, `*.jks` - Signing keys
- `android/signing_file/` - Release signing

### CRITICAL: Service Account Keys
**NEVER bundle service account keys (`client_key.json`) in app assets.**
- APKs can be extracted, exposing private keys
- Use Firebase SDK authentication instead
- If key was ever in assets: **REVOKE IT IMMEDIATELY** in Google Cloud Console

### Pre-Build Checklist
Before building release APK:
1. Run `flutter clean` to remove stale artifacts
2. Verify no `client_key.json` in `assets/` folder
3. Verify `.gitignore` includes all sensitive files
4. Check `pubspec.yaml` doesn't reference sensitive files
