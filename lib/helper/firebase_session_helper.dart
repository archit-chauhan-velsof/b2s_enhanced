import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

/// BOC: Firebase Session Helper
/// PURPOSE: Manages Firebase Anonymous Auth sessions for security rules
/// BY: Claude Code on 28-12-2025
///
/// Phase 2 Security Implementation:
/// - Signs in anonymously on app launch (gets auth.uid)
/// - Creates session in RTDB on enterprise login
/// - Security rules can then verify session belongs to enterprise
class FirebaseSessionHelper {
  static final FirebaseSessionHelper _instance = FirebaseSessionHelper._internal();
  factory FirebaseSessionHelper() => _instance;
  FirebaseSessionHelper._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _sessionsRef = FirebaseDatabase.instance.ref().child('sessions');

  /// Get current Firebase Auth UID (anonymous)
  String? get currentUid => _auth.currentUser?.uid;

  /// Check if user is signed in (anonymously)
  bool get isSignedIn => _auth.currentUser != null;

  /// Initialize Firebase Anonymous Auth
  /// Call this on app startup after Firebase.initializeApp()
  Future<String?> initializeAnonymousAuth() async {
    try {
      if (_auth.currentUser == null) {
        final userCredential = await _auth.signInAnonymously();
        if (kDebugMode) {
          print('FirebaseSessionHelper: Signed in anonymously with UID: ${userCredential.user?.uid}');
        }
        return userCredential.user?.uid;
      } else {
        if (kDebugMode) {
          print('FirebaseSessionHelper: Already signed in with UID: ${_auth.currentUser?.uid}');
        }
        return _auth.currentUser?.uid;
      }
    } catch (e) {
      if (kDebugMode) {
        print('FirebaseSessionHelper: Error signing in anonymously: $e');
      }
      // Don't throw - allow app to continue without session (backward compatible)
      return null;
    }
  }

  /// Create session on enterprise login
  /// This links the anonymous UID to an enterprise
  Future<bool> createSession({
    required String enterpriseId,
    required String email,
    required String userType,
  }) async {
    final uid = currentUid;
    if (uid == null) {
      if (kDebugMode) {
        print('FirebaseSessionHelper: Cannot create session - not signed in');
      }
      return false;
    }

    try {
      final sessionData = {
        'enterprise_id': enterpriseId,
        'email': email,
        'user_type': userType,
        'created_at': ServerValue.timestamp,
        'expires_at': DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch,
        'last_activity': ServerValue.timestamp,
      };

      await _sessionsRef.child(uid).set(sessionData);

      if (kDebugMode) {
        print('FirebaseSessionHelper: Session created for UID: $uid, Enterprise: $enterpriseId');
      }
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('FirebaseSessionHelper: Error creating session: $e');
      }
      return false;
    }
  }

  /// Update last activity timestamp
  /// Call this periodically to keep session fresh
  Future<void> updateLastActivity() async {
    final uid = currentUid;
    if (uid == null) return;

    try {
      await _sessionsRef.child(uid).update({
        'last_activity': ServerValue.timestamp,
      });
    } catch (e) {
      if (kDebugMode) {
        print('FirebaseSessionHelper: Error updating last activity: $e');
      }
    }
  }

  /// Clear session on logout
  Future<bool> clearSession() async {
    final uid = currentUid;
    if (uid == null) return true;

    try {
      await _sessionsRef.child(uid).remove();
      if (kDebugMode) {
        print('FirebaseSessionHelper: Session cleared for UID: $uid');
      }
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('FirebaseSessionHelper: Error clearing session: $e');
      }
      return false;
    }
  }

  /// Get current session data
  Future<Map<String, dynamic>?> getCurrentSession() async {
    final uid = currentUid;
    if (uid == null) return null;

    try {
      final snapshot = await _sessionsRef.child(uid).get();
      if (snapshot.exists) {
        return Map<String, dynamic>.from(snapshot.value as Map);
      }
    } catch (e) {
      if (kDebugMode) {
        print('FirebaseSessionHelper: Error getting session: $e');
      }
    }
    return null;
  }

  /// Validate session is not expired
  Future<bool> isSessionValid() async {
    final session = await getCurrentSession();
    if (session == null) return false;

    final expiresAt = session['expires_at'] as int?;
    if (expiresAt == null) return false;

    return DateTime.now().millisecondsSinceEpoch < expiresAt;
  }

  /// Switch enterprise (update session with new enterprise)
  Future<bool> switchEnterprise({
    required String newEnterpriseId,
    required String email,
    required String userType,
  }) async {
    return createSession(
      enterpriseId: newEnterpriseId,
      email: email,
      userType: userType,
    );
  }
}
