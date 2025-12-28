# B2S Enhanced Documentation

## Quick Links

| Document | Description |
|----------|-------------|
| [Implementation Log](IMPLEMENTATION_LOG.md) | Complete history of all features implemented |
| [Firebase Migration Guide](../firebase/SECURITY_MIGRATION_PLAN.md) | Security rules migration (Phase 1-3) |
| [Firebase Test Setup](../firebase/migration/README.md) | Setting up test Firebase environment |
| [Cloud Functions README](../firebase/README.md) | Password reset API setup |

---

## Quick Start Guide

### Building the App

```bash
# Debug (for development)
flutter run --flavor production

# Release APK (for distribution)
flutter build apk --flavor production --release

# APK will be at:
# build/app/outputs/flutter-apk/app-production-release.apk
```

### Updating Version

1. Edit `android/app/build.gradle.kts`:
   ```kotlin
   versionCode = 64        // Increment this
   versionName = "6.4"     // Update version string
   ```

2. Edit `lib/common/constants.dart`:
   ```dart
   String kAppVersion = '6.4';
   int kAppVersionCode = 64;
   ```

3. Build and release

### Firebase Management

```bash
# Login to Firebase CLI
firebase login

# Deploy security rules
cd firebase
firebase deploy --only database

# Deploy Cloud Functions
firebase deploy --only functions

# Backup database
cd firebase/migration
./backup_firebase.sh https://YOUR-DB.firebaseio.com backup_name
```

---

## Project Structure

```
b2s_enhanced/
├── android/                    # Android native code
│   └── app/
│       ├── build.gradle.kts    # Version, signing, flavors
│       └── src/
│           ├── production/     # Production google-services.json
│           └── testEnv/        # Test google-services.json
├── lib/                        # Flutter/Dart code
│   ├── common/                 # Shared utilities
│   ├── database/               # SQLite tables
│   ├── helper/                 # Firebase session helper
│   ├── provider/               # State management
│   └── screen/                 # UI screens
├── firebase/                   # Firebase configuration
│   ├── functions/              # Cloud Functions (password reset)
│   ├── migration/              # Backup/import scripts
│   ├── database.rules.json     # Current rules
│   └── database.rules.*.json   # Phase-specific rules
├── documentation/              # This folder
└── build/                      # Build outputs (generated)
    └── app/outputs/flutter-apk/
```

---

## GitHub Repository

**URL**: https://github.com/nsrivastava2/b2s_enhanced

### Recent PRs
| PR | Title | Status |
|----|-------|--------|
| #2 | Password Reset Feature | Merged |
| #3 | Phase 1 Security Rules | Merged |
| #4 | Phase 2 Session Auth | Merged |
| #5 | Phase 3 Full Lockdown | Merged |
| #6 | Test Environment Setup | Open |
