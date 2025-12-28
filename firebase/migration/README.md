# Firebase Test Environment Setup Guide

This guide walks you through creating a separate Firebase project for testing security rules before deploying to production.

## Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    CURRENT STATE                            │
│                                                             │
│  Production Firebase ──────────► Production App (5.6.0)    │
│  (insecure rules)                                           │
└─────────────────────────────────────────────────────────────┘

                          ↓ GOAL ↓

┌─────────────────────────────────────────────────────────────┐
│                    TEST ENVIRONMENT                         │
│                                                             │
│  Test Firebase ─────────────────► Test App (5.7.0+)        │
│  (Phase 3 rules)                  - With session auth       │
│                                   - With force update check │
│                                                             │
│  Production Firebase ───────────► Old App (5.6.0)          │
│  (Phase 2 rules)                  - Still works             │
└─────────────────────────────────────────────────────────────┘
```

## Step-by-Step Guide

### Step 1: Backup Production Database

**CRITICAL: Do this first before any changes!**

1. Get your production Firebase database URL from Firebase Console:
   - Go to https://console.firebase.google.com
   - Select your production project
   - Click "Realtime Database" in the sidebar
   - Copy the URL (e.g., `https://barcodetosheet-xxxxx.firebaseio.com`)

2. Run the backup script:
   ```bash
   cd firebase/migration
   chmod +x backup_firebase.sh
   ./backup_firebase.sh https://your-production-db.firebaseio.com production
   ```

3. Verify backup:
   ```bash
   ls -la backups/
   # Should see: production_YYYYMMDD_HHMMSS.json
   ```

**Alternative: Manual backup from Firebase Console**

1. Go to Firebase Console → Realtime Database → Data tab
2. Click the three dots menu (⋮) at the top right
3. Select "Export JSON"
4. Save the file as `backups/production_manual_backup.json`

---

### Step 2: Create Test Firebase Project

1. Go to https://console.firebase.google.com
2. Click "Add project"
3. Name it something like: `barcodetosheet-test`
4. Disable Google Analytics (not needed for testing)
5. Click "Create project"

#### Enable Realtime Database

1. In the new project, click "Realtime Database"
2. Click "Create Database"
3. Choose a location (same region as production is best)
4. Start in **test mode** (we'll set proper rules after import)
5. Click "Enable"

#### Get Configuration

1. Click the gear icon → "Project settings"
2. Under "Your apps", click the Android icon
3. Download `google-services.json`
4. Save it somewhere safe (you'll need it for the test app)

---

### Step 3: Import Data to Test Project

1. Get your NEW test database URL from Firebase Console

2. Run the import script:
   ```bash
   cd firebase/migration
   chmod +x import_firebase.sh
   ./import_firebase.sh https://barcodetosheet-test.firebaseio.com backups/production_YYYYMMDD.json
   ```

3. Verify in Firebase Console that all data is present:
   - enterprises
   - users
   - sheets
   - sheet_columns
   - sheet_values

---

### Step 4: Deploy Security Rules to Test Project

1. Navigate to the firebase directory:
   ```bash
   cd firebase
   ```

2. Initialize Firebase for the test project:
   ```bash
   firebase use --add
   # Select your test project
   # Give it alias: test
   ```

3. Deploy Phase 2 or Phase 3 rules:
   ```bash
   # For Phase 2 (backward compatible)
   cp database.rules.phase2.json database.rules.json
   firebase deploy --only database --project test

   # For Phase 3 (full lockdown)
   cp database.rules.phase3.json database.rules.json
   firebase deploy --only database --project test
   ```

---

### Step 5: Configure Test App Build

Create a test flavor of the app that uses the test Firebase:

#### Option A: Separate google-services.json (Recommended)

1. Create a test directory structure:
   ```
   android/app/src/
   ├── main/                          # Production (current)
   │   └── google-services.json
   ├── testEnv/                       # Test environment
   │   └── google-services.json
   ```

2. Add the test google-services.json to `android/app/src/testEnv/`

3. Update `android/app/build.gradle.kts`:
   ```kotlin
   android {
       // ... existing config ...

       flavorDimensions += "environment"
       productFlavors {
           create("production") {
               dimension = "environment"
               // Uses main/google-services.json
           }
           create("testEnv") {
               dimension = "environment"
               applicationIdSuffix = ".test"
               versionNameSuffix = "-test"
           }
       }
   }
   ```

4. Build and run test version:
   ```bash
   flutter run --flavor testEnv
   ```

#### Option B: Environment Variable (Quick Testing)

For quick local testing, you can swap google-services.json:

```bash
# Backup production config
cp android/app/google-services.json android/app/google-services.prod.json

# Use test config
cp /path/to/test/google-services.json android/app/google-services.json

# Build and test
flutter run

# Restore production config
cp android/app/google-services.prod.json android/app/google-services.json
```

---

### Step 6: Test Scenarios

#### Test 1: Old App Behavior (Phase 2 Rules)

With Phase 2 rules deployed:
- [ ] Old app can read enterprises list
- [ ] Old app can log in with existing credentials
- [ ] Old app can create/edit sheets
- [ ] Old app can add data to sheets

#### Test 2: New App Behavior (Phase 2 Rules)

With new app (5.7.0+) on test Firebase:
- [ ] App initializes anonymous auth on startup
- [ ] App creates session on enterprise login
- [ ] Session is stored in `/sessions/{uid}`
- [ ] App can read/write data
- [ ] Logout clears session

#### Test 3: Phase 3 Full Lockdown

Switch to Phase 3 rules:
```bash
cp database.rules.phase3.json database.rules.json
firebase deploy --only database --project test
```

Test with new app:
- [ ] New app still works (has session auth)
- [ ] Reading data works
- [ ] Writing data works

Test old app behavior:
- [ ] Old app CANNOT read data (401 errors)
- [ ] Old app sees force update dialog (if app_config is set)

#### Test 4: Force Update Mechanism

1. Set minimum version in test Firebase Console:
   ```
   /app_config/minimum_version_code: 57
   ```

2. Run app with version code 56 (current)
3. Should see force update dialog

---

### Step 7: Rollback Plan

If testing reveals issues:

1. **Keep production as-is** - no changes to production Firebase
2. **Fix issues in code** - update app code
3. **Redeploy to test** - test again
4. **Only deploy to production when confident**

---

## Quick Reference

### Database URLs

| Environment | URL | Rules |
|-------------|-----|-------|
| Production | `https://YOUR-PROD.firebaseio.com` | Phase 2 (current) |
| Test | `https://YOUR-TEST.firebaseio.com` | Phase 2 or 3 |

### Firebase CLI Commands

```bash
# List projects
firebase projects:list

# Switch project
firebase use test
firebase use production

# Deploy rules only
firebase deploy --only database

# Export data (authenticated)
firebase database:get / --project <id> > backup.json

# Import data (authenticated)
firebase database:set / --project <id> --data "$(cat backup.json)"
```

### Security Rule Files

| File | Description | Use Case |
|------|-------------|----------|
| `database.rules.phase1.json` | Validation only | Initial protection |
| `database.rules.phase2.json` | Session auth + backward compatible | Transition period |
| `database.rules.phase3.json` | Full lockdown | Final state |

---

## Troubleshooting

### "Permission denied" on export

Your production database may have read rules that prevent full export. Options:
1. Temporarily set root `.read: true` (risky!)
2. Export from Firebase Console (manual)
3. Export individual paths that are readable

### "Unauthorized" on import

Your test database needs write permissions:
1. In Firebase Console → Rules tab
2. Temporarily set: `{".read": true, ".write": true}`
3. Run import
4. Set proper rules

### App can't connect to test Firebase

1. Verify `google-services.json` has correct project ID
2. Rebuild app completely: `flutter clean && flutter pub get && flutter run`
3. Check package name matches Firebase app configuration

### Session not being created

1. Check anonymous auth is enabled in Firebase Console → Authentication
2. Look for errors in console/logs
3. Verify FirebaseSessionHelper is initialized in main.dart

---

## Files in This Directory

```
migration/
├── README.md              # This guide
├── backup_firebase.sh     # Export script
├── import_firebase.sh     # Import script
└── backups/               # Backup files (created on first run)
    └── *.json             # Database snapshots
```
