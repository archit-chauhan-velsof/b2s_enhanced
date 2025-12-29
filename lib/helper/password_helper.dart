import 'dart:convert';
import 'package:bcrypt/bcrypt.dart';
import 'package:crypto/crypto.dart';

/// BOC: Password Helper - Secure Password Hashing with Migration Support
/// PURPOSE: Migrate from MD5 to bcrypt while maintaining backward compatibility
/// BY: Claude Code on 29-12-2025
/// GitHub Issue: #21
///
/// Migration Strategy (Lazy Migration):
/// 1. New passwords are always hashed with bcrypt
/// 2. On login, check if stored hash is MD5 (32 hex chars) or bcrypt ($2b$)
/// 3. If MD5: verify with MD5, then upgrade to bcrypt in database
/// 4. If bcrypt: verify with bcrypt directly
///
/// Bcrypt hash format: $2b$10$SALT_22_CHARS_HASH_31_CHARS (60 chars total)
/// MD5 hash format: 32 hexadecimal characters
class PasswordHelper {
  // Bcrypt cost factor (10-12 recommended for production)
  // Higher = slower but more secure
  static const int _bcryptCost = 10;

  /// Hash a password using bcrypt (for new passwords)
  /// Returns a 60-character bcrypt hash
  static String hashPassword(String password) {
    final salt = BCrypt.gensalt(logRounds: _bcryptCost);
    return BCrypt.hashpw(password, salt);
  }

  /// Verify a password against a stored hash
  /// Supports both bcrypt and legacy MD5 hashes
  /// Returns a PasswordVerificationResult with verification status and migration info
  static PasswordVerificationResult verifyPassword(String password, String storedHash) {
    if (storedHash.isEmpty) {
      return PasswordVerificationResult(
        isValid: false,
        needsMigration: false,
        newHash: null,
      );
    }

    // Check if it's a bcrypt hash (starts with $2a$, $2b$, or $2y$)
    if (_isBcryptHash(storedHash)) {
      final isValid = BCrypt.checkpw(password, storedHash);
      return PasswordVerificationResult(
        isValid: isValid,
        needsMigration: false,
        newHash: null,
      );
    }

    // Check if it's an MD5 hash (32 hex characters)
    if (_isMD5Hash(storedHash)) {
      final md5Hash = _generateMD5Hash(password);
      final isValid = md5Hash == storedHash;

      if (isValid) {
        // Password is valid but uses legacy MD5 - needs migration to bcrypt
        final newBcryptHash = hashPassword(password);
        return PasswordVerificationResult(
          isValid: true,
          needsMigration: true,
          newHash: newBcryptHash,
        );
      }

      return PasswordVerificationResult(
        isValid: false,
        needsMigration: false,
        newHash: null,
      );
    }

    // Unknown hash format
    return PasswordVerificationResult(
      isValid: false,
      needsMigration: false,
      newHash: null,
    );
  }

  /// Check if a hash is in bcrypt format
  static bool _isBcryptHash(String hash) {
    // Bcrypt hashes start with $2a$, $2b$, or $2y$ and are 60 characters
    return hash.length == 60 &&
        (hash.startsWith(r'$2a$') ||
            hash.startsWith(r'$2b$') ||
            hash.startsWith(r'$2y$'));
  }

  /// Check if a hash is in MD5 format (32 hex characters)
  static bool _isMD5Hash(String hash) {
    if (hash.length != 32) return false;
    // Check if all characters are valid hex
    return RegExp(r'^[a-fA-F0-9]{32}$').hasMatch(hash);
  }

  /// Generate MD5 hash (only for verifying legacy passwords)
  /// DO NOT use for new passwords - use hashPassword() instead
  static String _generateMD5Hash(String input) {
    final bytes = utf8.encode(input);
    final digest = md5.convert(bytes);
    return digest.toString();
  }

  /// Check if a stored hash needs migration (is MD5)
  static bool needsMigration(String storedHash) {
    return _isMD5Hash(storedHash);
  }

  /// Check if a stored hash is using bcrypt
  static bool isBcryptHash(String storedHash) {
    return _isBcryptHash(storedHash);
  }
}

/// Result of password verification
class PasswordVerificationResult {
  /// Whether the password is valid
  final bool isValid;

  /// Whether the password hash needs to be migrated from MD5 to bcrypt
  final bool needsMigration;

  /// The new bcrypt hash (only set if needsMigration is true and isValid is true)
  final String? newHash;

  PasswordVerificationResult({
    required this.isValid,
    required this.needsMigration,
    required this.newHash,
  });
}
/// EOC: Password Helper
