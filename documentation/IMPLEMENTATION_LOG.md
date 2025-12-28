# B2S Enhanced - Implementation Log

This document tracks all features and changes implemented in the b2s_enhanced project.

---

## Table of Contents
1. [Project Overview](#project-overview)
2. [Features Implemented](#features-implemented)
3. [Firebase Security Migration](#firebase-security-migration)
4. [Build & APK Guide](#build--apk-guide)
5. [Firebase Project Setup](#firebase-project-setup)

---

## Project Overview

**Repository**: https://github.com/nsrivastava2/b2s_enhanced
**Platform**: Flutter (Android/iOS)
**Backend**: Firebase Realtime Database + Cloud Functions

### Subscription Tiers
| Tier | Features | Storage |
|------|----------|---------|
| Standard | Basic barcode scanning | SQLite (local) |
| Pro+ | Custom sheets, calculated fields | SQLite (local) |
| Enterprise | Multi-user, cloud sync | Firebase RTDB |

---

## Features Implemented

### 1. Calculated Fields (Pre-existing, reviewed Dec 2025)
**PR**: Part of initial codebase
**Files**:
- `lib/screen/pro/sheets_screen_inventory.dart`
- `lib/database/sheet_columns.dart`

**Purpose**: Auto-increment/decrement values based on barcode scans.

**Database Columns**:
- `calculation_rule`: "Increase by" or "Decrease by"
- `calculation_dep_column`: Column ID to modify
- `calculation_frequency_column`: How much to change

---

### 2. Password Reset Feature (Dec 2025)
**PR #2**: Merged to main

**Purpose**: Allow Enterprise users to reset forgotten passwords via email.

#### Backend (Firebase Cloud Functions)
**Location**: `firebase/functions/index.js`

**Endpoints**:
| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/requestPasswordReset` | POST | Sends reset email with token |
| `/resetPassword` | POST | Validates token, updates password |
| `/getAccountInfo` | POST | Retrieves org name, admin info |

**SMTP Configuration** (Mailgun):
```bash
firebase functions:config:set \
  smtp.host="smtp.mailgun.org" \
  smtp.port="587" \
  smtp.user="postmaster@your-domain.mailgun.org" \
  smtp.pass="your-mailgun-password" \
  smtp.from="noreply@your-domain.com"
```

#### Frontend (Flutter)
**New Files**:
- `lib/screen/enterprise/forgot_password_screen.dart` - Email input, sends reset request
- `lib/screen/enterprise/reset_password_screen.dart` - Token + new password input

**Modified Files**:
- `lib/screen/enterprise/login.dart` - Added "Forgot Password?" link
- `lib/common/api_constants.dart` - Cloud Function URLs
- `lib/routes.dart` - New routes

---

### 3. Firebase Security Migration (Dec 2025)
**PRs**: #3 (Phase 1), #4 (Phase 2), #5 (Phase 3)

**Problem**: Database had fully open rules (`.read: true, .write: true`)

**Solution**: 3-phase migration maintaining backward compatibility

#### Phase 1: Validation Rules (PR #3)
**File**: `firebase/database.rules.phase1.json`
- Added data structure validation
- Enforces required fields
- Limits string lengths
- Still allows all reads/writes

#### Phase 2: Session-Based Auth (PR #4)
**File**: `firebase/database.rules.phase2.json`

**Key Pattern** (backward compatible):
```json
".write": "auth == null || root.child('sessions').child(auth.uid).child('enterprise_id').val() == $enterpriseId"
```

**New Files**:
- `lib/helper/firebase_session_helper.dart` - Session management singleton

**Modified Files**:
- `lib/main.dart` - Initialize anonymous auth on startup
- `lib/screen/enterprise/login.dart` - Create session on login
- `lib/screen/enterprise/enterprise_setup.dart` - Create session for new admin
- `lib/common/common_methods.dart` - Clear session on logout

#### Phase 3: Full Lockdown (PR #5)
**File**: `firebase/database.rules.phase3.json`

**Key Changes**:
- Requires `auth != null` for all operations
- Force update mechanism via `/app_config/minimum_version_code`

**New Constants** (`lib/common/constants.dart`):
```dart
String kAppVersion = '5.6.0';
int kAppVersionCode = 56;  // For numeric comparison
```

**Modified Files**:
- `lib/screen/splash_screen.dart` - Checks minimum version on startup
- `lib/common/common_methods.dart` - `showForceUpdateDialog` accepts custom message

---

### 4. Firebase Test Environment (PR #6)
**Purpose**: Safe testing of security rules before production deployment

**New Files**:
```
firebase/migration/
├── README.md              # Step-by-step migration guide
├── backup_firebase.sh     # Export RTDB to JSON
├── import_firebase.sh     # Import JSON to RTDB
└── backups/               # Backup storage

android/app/src/
├── production/README.txt  # Production Firebase config
└── testEnv/README.txt     # Test Firebase config
```

**Modified Files**:
- `android/app/build.gradle.kts` - Added product flavors

**Build Commands**:
```bash
flutter run --flavor production    # Uses production Firebase
flutter run --flavor testEnv       # Uses test Firebase
```

---

## Firebase Security Migration

### Current State
- **Production**: Phase 2 rules (backward compatible)
- **Recommended**: Deploy Phase 2, wait for adoption, then Phase 3

### Migration Timeline
```
Phase 1          Phase 2          Phase 3
   │                │                │
   ▼                ▼                ▼
Validation    Session Auth     Full Lockdown
Only          + Backward       + Force Update
              Compatible
```

### Security Rules Files
| File | Purpose | When to Use |
|------|---------|-------------|
| `database.rules.phase1.json` | Validation only | Initial protection |
| `database.rules.phase2.json` | Session + backward compat | Current recommended |
| `database.rules.phase3.json` | Full lockdown | After adoption period |
| `database.rules.json` | Currently deployed | Copy from phase file |

### Deploy Rules
```bash
cd firebase
cp database.rules.phase2.json database.rules.json
firebase deploy --only database
```

---

## Build & APK Guide

### APK Output Locations

After building, APKs are stored in:

```
build/app/outputs/flutter-apk/
├── app-production-debug.apk      # Debug build, production Firebase
├── app-production-release.apk    # Release build, production Firebase
├── app-testEnv-debug.apk         # Debug build, test Firebase
└── app-testEnv-release.apk       # Release build, test Firebase
```

### Build Commands

#### Debug Builds (for testing)
```bash
# Production Firebase
flutter run --flavor production

# Test Firebase
flutter run --flavor testEnv
```

#### Release Builds (for distribution)
```bash
# Production Release APK
flutter build apk --flavor production --release

# Test Release APK
flutter build apk --flavor testEnv --release

# App Bundle for Play Store
flutter build appbundle --flavor production --release
```

### APK Location After Build
```bash
# Find your APK
ls -la build/app/outputs/flutter-apk/

# Copy to desktop for easy access
cp build/app/outputs/flutter-apk/app-production-release.apk ~/Desktop/
```

### Version Management

Update version in `android/app/build.gradle.kts`:
```kotlin
defaultConfig {
    versionCode = 63        // Increment for each release
    versionName = "6.3"     // User-visible version
}
```

Also update `lib/common/constants.dart`:
```dart
String kAppVersion = '6.3';
int kAppVersionCode = 63;
```

---

## Firebase Project Setup

### Creating a New Firebase Project

1. **Go to Firebase Console**
   - URL: https://console.firebase.google.com
   - Sign in with Google account

2. **Create Project**
   - Click "Add project"
   - Enter project name (e.g., `barcodetosheet-test`)
   - Disable Google Analytics (optional for test)
   - Click "Create project"

3. **Enable Realtime Database**
   - In sidebar, click "Realtime Database"
   - Click "Create Database"
   - Choose region (same as production preferred)
   - Start in **test mode** (we'll add rules later)
   - Click "Enable"

4. **Add Android App**
   - Click gear icon → "Project settings"
   - Under "Your apps", click Android icon
   - Package name:
     - Production: `com.vel.barcodetosheet`
     - Test: `com.vel.barcodetosheet.test`
   - App nickname: "Barcode to Sheet" (or "Test")
   - Skip SHA-1 for now (can add later)
   - Click "Register app"
   - Download `google-services.json`

5. **Enable Authentication**
   - In sidebar, click "Authentication"
   - Click "Get started"
   - Under "Sign-in providers", enable "Anonymous"
   - This is required for session-based security

### Updating Firebase Configuration

#### For Production
1. Download `google-services.json` from production Firebase project
2. Place in `android/app/src/production/google-services.json`

#### For Test Environment
1. Download `google-services.json` from test Firebase project
2. Place in `android/app/src/testEnv/google-services.json`

### Firebase CLI Setup

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login (opens browser)
firebase login

# List your projects
firebase projects:list

# Initialize in project directory
cd firebase
firebase init

# Select project
firebase use --add
# Choose project, give alias (production/test)

# Switch between projects
firebase use production
firebase use test

# Deploy rules
firebase deploy --only database

# Deploy Cloud Functions
firebase deploy --only functions
```

### Backing Up & Restoring Data

#### Backup (Export)
```bash
cd firebase/migration
./backup_firebase.sh https://your-project.firebaseio.com backup_name
# Creates: backups/backup_name_YYYYMMDD_HHMMSS.json
```

#### Restore (Import)
```bash
./import_firebase.sh https://target-project.firebaseio.com backups/backup_file.json
```

#### Manual Backup (Firebase Console)
1. Go to Firebase Console → Realtime Database
2. Click the three dots menu (⋮)
3. Select "Export JSON"
4. Save the file

#### Manual Import (Firebase Console)
1. Go to Firebase Console → Realtime Database
2. Click the three dots menu (⋮)
3. Select "Import JSON"
4. Choose your backup file

---

## Quick Reference

### Git Workflow
```bash
# Create feature branch
git checkout -b feature/my-feature

# Make changes, then commit
git add .
git commit -m "feat: Description"

# Push and create PR
git push -u origin feature/my-feature
gh pr create --title "feat: Title" --body "Description"

# After PR approval
gh pr merge <PR-number>
git checkout main
git pull
```

### Common Commands
```bash
# Run app
flutter run --flavor production

# Build release APK
flutter build apk --flavor production --release

# Deploy Firebase rules
firebase deploy --only database

# Deploy Cloud Functions
firebase deploy --only functions

# Check Firebase login
firebase login:list
```

### Important Files
| File | Purpose |
|------|---------|
| `lib/common/constants.dart` | App version, feature flags |
| `lib/routes.dart` | Navigation routes |
| `firebase/database.rules.json` | Current security rules |
| `firebase/functions/index.js` | Cloud Functions |
| `android/app/build.gradle.kts` | Android config, versions |

---

## Pending Work

1. **Deploy Phase 2 to Production** - When ready, copy phase2 rules
2. **Wait for Adoption** - 3-6 months for users to update
3. **Deploy Phase 3** - Full lockdown with force update
4. **Monitor** - Check Firebase Console for denied operations

---

*Last Updated: December 28, 2025*
*Maintained by: Claude Code*
