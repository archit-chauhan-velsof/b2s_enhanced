# Firebase Security Migration Plan

## Current Problem
- App uses **custom authentication** (email/password in RTDB with MD5)
- Firebase Auth is NOT used, so `auth.uid` is unavailable in security rules
- Current rules are fully open: `.read: true, .write: true`
- Anyone with database URL can read/write all data

## Migration Strategy (3 Phases)

### Phase 1: Validation Rules (No App Update Required)
**Timeline: Immediate**
**Risk: Low**

Add validation rules that:
- Enforce data structure (prevent garbage data)
- Validate required fields exist
- Limit string lengths (prevent abuse)
- Still allow all reads/writes but with structure enforcement

**Result**: Prevents data corruption, reduces abuse potential

---

### Phase 2: Firebase Anonymous Auth + Session Tokens
**Timeline: Next app release**
**Risk: Medium (requires app update)**

1. App signs in anonymously on launch → gets Firebase `auth.uid`
2. On enterprise login, store session: `/sessions/{auth.uid}` → `{enterpriseId, email, expiry}`
3. Security rules check: user has valid session for that enterprise
4. Old app versions continue working (transition period)

**Result**: Proper authentication while maintaining backward compatibility

---

### Phase 3: Full Lockdown
**Timeline: 3-6 months after Phase 2**
**Risk: Medium (drops old app support)**

1. Require Firebase Auth for all operations
2. Remove open rules
3. Force update for very old app versions

**Result**: Fully secure database

---

## Phase 1 Rules (Apply Now)

These rules add validation WITHOUT breaking existing apps:

```json
{
  "rules": {
    // App config - read only
    "force_update": {
      ".read": true,
      ".write": false
    },

    // Enterprises - validate structure
    "enterprises": {
      ".read": true,
      "$enterpriseId": {
        ".write": true,
        ".validate": "newData.hasChildren(['enterprise_name', 'unique_enterprise_id', 'owner_id'])",
        "enterprise_name": {
          ".validate": "newData.isString() && newData.val().length > 0 && newData.val().length <= 200"
        },
        "unique_enterprise_id": {
          ".validate": "newData.isString() && newData.val().length > 0 && newData.val().length <= 50"
        },
        "owner_id": {
          ".validate": "newData.isString()"
        },
        "has_subscription": {
          ".validate": "newData.isBoolean()"
        },
        "number_of_users": {
          ".validate": "newData.isNumber() && newData.val() >= 0 && newData.val() <= 1000"
        }
      }
    },

    // Users - validate structure, scope to enterprise
    "users": {
      ".read": true,
      "$enterpriseId": {
        "$userId": {
          ".write": true,
          ".validate": "newData.hasChildren(['email_id', 'user_name'])",
          "email_id": {
            ".validate": "newData.isString() && newData.val().length <= 254"
          },
          "password": {
            ".validate": "newData.isString() && (newData.val().length == 32 || newData.val().length == 60)"
          },
          "user_name": {
            ".validate": "newData.isString() && newData.val().length <= 100"
          },
          "user_type": {
            ".validate": "newData.isString() && (newData.val() == 'Admin' || newData.val() == 'Normal')"
          }
        }
      }
    },

    // Sheets - scoped to enterprise
    "sheets": {
      ".read": true,
      "$enterpriseId": {
        ".write": true,
        "$sheetId": {
          ".validate": "newData.hasChildren(['sheet_name'])",
          "sheet_name": {
            ".validate": "newData.isString() && newData.val().length > 0 && newData.val().length <= 200"
          }
        }
      }
    },

    // Sheet columns - scoped to enterprise/sheet
    "sheet_columns": {
      ".read": true,
      "$enterpriseId": {
        "$sheetId": {
          ".write": true,
          "$columnId": {
            ".validate": "newData.hasChildren(['column_name'])",
            "column_name": {
              ".validate": "newData.isString() && newData.val().length <= 100"
            }
          }
        }
      }
    },

    // Sheet values - scoped to enterprise/sheet
    "sheet_values": {
      ".read": true,
      "$enterpriseId": {
        "$sheetId": {
          ".write": true
        }
      }
    },

    // Enterprise users map
    "enterprise_users_map": {
      ".read": true,
      "$encodedEmail": {
        ".write": true
      }
    },

    // Password reset tokens (from Cloud Functions)
    "password_reset_tokens": {
      ".read": true,
      ".write": true,
      "$encodedEmail": {
        ".validate": "newData.hasChildren(['token', 'expiry'])",
        "token": {
          ".validate": "newData.isString() && newData.val().length == 64"
        },
        "expiry": {
          ".validate": "newData.isNumber()"
        }
      }
    },

    // Deny all other paths
    "$other": {
      ".read": false,
      ".write": false
    }
  }
}
```

## Phase 2 Implementation (New App Version)

### Step 1: Add Firebase Anonymous Auth to App

```dart
// In main.dart or app initialization
import 'package:firebase_auth/firebase_auth.dart';

Future<void> initializeFirebaseAuth() async {
  final auth = FirebaseAuth.instance;

  // Sign in anonymously if not already signed in
  if (auth.currentUser == null) {
    await auth.signInAnonymously();
  }
}
```

### Step 2: Create Session on Enterprise Login

```dart
// After successful enterprise login
Future<void> createSession(String enterpriseId, String email) async {
  final auth = FirebaseAuth.instance;
  final uid = auth.currentUser?.uid;

  if (uid != null) {
    final sessionRef = FirebaseDatabase.instance.ref().child('sessions').child(uid);
    await sessionRef.set({
      'enterprise_id': enterpriseId,
      'email': email,
      'created_at': ServerValue.timestamp,
      'expires_at': DateTime.now().add(Duration(days: 30)).millisecondsSinceEpoch,
    });
  }
}
```

### Step 3: Update Security Rules for Phase 2

```json
{
  "rules": {
    "sessions": {
      "$uid": {
        ".read": "auth != null && auth.uid == $uid",
        ".write": "auth != null && auth.uid == $uid"
      }
    },

    "sheets": {
      "$enterpriseId": {
        // Allow if: no auth (old app) OR has valid session for this enterprise
        ".read": "auth == null || root.child('sessions').child(auth.uid).child('enterprise_id').val() == $enterpriseId",
        ".write": "auth == null || root.child('sessions').child(auth.uid).child('enterprise_id').val() == $enterpriseId"
      }
    }
    // ... similar for other paths
  }
}
```

## Testing Phase 1 Rules

Before applying to production:

1. **Export current data** as backup
2. **Test in Firebase Emulator**:
   ```bash
   firebase emulators:start --only database
   ```
3. **Test all app operations**:
   - Login
   - Create enterprise
   - Add users
   - Create sheets
   - Add data to sheets
   - Password reset

## Rollback Plan

If issues occur after applying Phase 1 rules:

```json
{
  "rules": {
    ".read": true,
    ".write": true
  }
}
```

Apply via Firebase Console immediately.

## Monitoring

After applying rules, monitor:
- Firebase Console → Database → Usage
- Check for denied operations in logs
- Monitor user complaints about data access

---

## Phase 3: Full Lockdown (Detailed Guide)

### Prerequisites
1. Phase 2 app has been released for 3-6 months
2. Most users have updated to Phase 2 app
3. You're ready to drop support for old app versions

### Step 1: Set Force Update in Firebase

Before deploying Phase 3 rules, set the minimum version in Firebase RTDB:

```json
// In Firebase Console, create /app_config node:
{
  "app_config": {
    "minimum_version": "5.7.0",
    "minimum_version_code": 57,
    "update_message": "A critical security update is required. Please update to continue using the app.",
    "play_store_url": "https://play.google.com/store/apps/details?id=your.package.name",
    "app_store_url": "https://apps.apple.com/app/your-app-id"
  }
}
```

**IMPORTANT**: Set `minimum_version_code` to the version code of the FIRST app release that has Phase 2 (session-based auth). Any app below this version will be forced to update.

### Step 2: Wait for Force Update to Propagate

1. Wait 24-48 hours after setting `app_config`
2. Monitor app store analytics for update adoption
3. Check Firebase Analytics for version distribution

### Step 3: Deploy Phase 3 Rules

```bash
cd firebase
cp database.rules.phase3.json database.rules.json
firebase deploy --only database
```

### Phase 3 Rules Summary

| Path | Read | Write |
|------|------|-------|
| `/force_update` | `true` | `false` |
| `/app_config` | `true` | `false` |
| `/sessions/{uid}` | `auth.uid == $uid` | `auth.uid == $uid` |
| `/enterprises` | `auth != null` | Session must match enterprise |
| `/users` | `auth != null` | Session must match enterprise |
| `/sheets` | `auth != null` | Session must match enterprise |
| `/sheet_columns` | `auth != null` | Session must match enterprise |
| `/sheet_values` | `auth != null` | Session must match enterprise |
| `/password_reset_tokens` | `true` | `true` (Cloud Functions) |

### What Happens to Old App Users

1. Old app opens → checks `/app_config/minimum_version_code`
2. If app version < minimum → Force Update dialog shown
3. User cannot dismiss dialog → must update
4. After update → new app has session auth → works with Phase 3 rules

### Rollback Plan for Phase 3

If critical issues occur, rollback to Phase 2 rules:

```bash
cd firebase
cp database.rules.phase2.json database.rules.json
firebase deploy --only database
```

This immediately restores backward compatibility.

### Timeline Summary

```
Phase 1 (Done)     Phase 2 (Done)     Wait Period        Phase 3
    │                   │                 │                 │
    ▼                   ▼                 ▼                 ▼
Validation         Session Auth      3-6 months       Full Lockdown
Rules Only         + Backward        for users        + Force Update
                   Compatible        to update
```

---

## Quick Reference: Firebase Console Commands

### Set minimum_version for Phase 3 Force Update

In Firebase Console → Realtime Database → Add data:

**Path**: `app_config`

**Value**:
```json
{
  "minimum_version": "5.7.0",
  "minimum_version_code": 57,
  "update_message": "A critical security update is required. Please update to continue."
}
```

### Check Active Sessions

```
/sessions → Shows all active user sessions with enterprise_id
```

### Emergency: Disable All Security (Not Recommended)

```json
{
  "rules": {
    ".read": true,
    ".write": true
  }
}
```
