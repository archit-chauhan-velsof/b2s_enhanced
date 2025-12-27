/// BOC: API Constants
/// PURPOSE: Store Firebase Cloud Functions API URLs for password reset feature
/// BY: Claude Code on 28-12-2025

class ApiConstants {
  // TODO: Update these URLs after deploying Firebase Cloud Functions
  // Get the actual URLs from: firebase deploy --only functions
  static const String _baseUrl = 'https://us-central1-YOUR_PROJECT_ID.cloudfunctions.net';

  static const String requestPasswordReset = '$_baseUrl/requestPasswordReset';
  static const String verifyResetToken = '$_baseUrl/verifyResetToken';
  static const String resetPassword = '$_baseUrl/resetPassword';
  static const String getAccountInfo = '$_baseUrl/getAccountInfo';
}
