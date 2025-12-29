/**
 * Firebase Cloud Functions for Barcode to Sheet Password Reset
 * PURPOSE: Handle password reset, account info recovery for Enterprise users
 * BY: Claude Code on 28-12-2025
 *
 * Environment Variables Required:
 * - SMTP_HOST: SMTP server host (e.g., smtp.mailgun.org)
 * - SMTP_PORT: SMTP port (e.g., 587)
 * - SMTP_USER: SMTP username
 * - SMTP_PASS: SMTP password
 * - SMTP_FROM: Sender email address
 * - APP_NAME: Application name for emails (default: Barcode to Sheet)
 */

const functions = require('firebase-functions');
const admin = require('firebase-admin');
const nodemailer = require('nodemailer');
const crypto = require('crypto');
// BOC: Fix for GitHub Issue #21 - bcrypt password hashing
// BY: Claude Code on 29-12-2025
const bcrypt = require('bcryptjs');
// EOC: Fix for GitHub Issue #21
const cors = require('cors')({origin: true});

admin.initializeApp();
const db = admin.database();

// SMTP Configuration (configurable via environment variables)
const getTransporter = () => {
  const config = functions.config();
  return nodemailer.createTransport({
    host: config.smtp?.host || process.env.SMTP_HOST || 'smtp.mailgun.org',
    port: parseInt(config.smtp?.port || process.env.SMTP_PORT || '587'),
    secure: false,
    auth: {
      user: config.smtp?.user || process.env.SMTP_USER,
      pass: config.smtp?.pass || process.env.SMTP_PASS,
    },
  });
};

const getFromEmail = () => {
  const config = functions.config();
  return config.smtp?.from || process.env.SMTP_FROM || 'noreply@barcodetosheet.com';
};

const getAppName = () => {
  const config = functions.config();
  return config.app?.name || process.env.APP_NAME || 'Barcode to Sheet';
};

// BOC: Fix for GitHub Issue #21 - bcrypt password hashing
// BY: Claude Code on 29-12-2025

// Generate bcrypt hash (secure password hashing)
const BCRYPT_ROUNDS = 10;
const generateBcryptHash = (input) => {
  return bcrypt.hashSync(input, BCRYPT_ROUNDS);
};

// Generate MD5 hash (DEPRECATED - only for legacy password verification during migration)
const generateMD5Hash = (input) => {
  return crypto.createHash('md5').update(input).digest('hex');
};

// Check if hash is bcrypt format
const isBcryptHash = (hash) => {
  return hash && hash.length === 60 &&
    (hash.startsWith('$2a$') || hash.startsWith('$2b$') || hash.startsWith('$2y$'));
};
// EOC: Fix for GitHub Issue #21

// Generate secure reset token
const generateResetToken = () => {
  return crypto.randomBytes(32).toString('hex');
};

// Encode email for Firebase key (matching Flutter's implementation)
const encodeEmail = (email) => {
  return email.replace(/\./g, ',');
};

/**
 * Request Password Reset
 * Finds user by email, generates reset token, sends email
 */
exports.requestPasswordReset = functions.https.onRequest((req, res) => {
  cors(req, res, async () => {
    if (req.method !== 'POST') {
      return res.status(405).json({success: false, message: 'Method not allowed'});
    }

    try {
      const {email} = req.body;

      if (!email) {
        return res.status(400).json({success: false, message: 'Email is required'});
      }

      const normalizedEmail = email.trim().toLowerCase();
      const encodedEmail = encodeEmail(normalizedEmail);

      // Search for user across all enterprises
      const usersSnapshot = await db.ref('users').once('value');
      const usersData = usersSnapshot.val();

      let foundUser = null;
      let foundEnterpriseId = null;

      if (usersData) {
        for (const enterpriseId in usersData) {
          const enterpriseUsers = usersData[enterpriseId];
          for (const userId in enterpriseUsers) {
            const user = enterpriseUsers[userId];
            if (user.email_id && user.email_id.toLowerCase() === normalizedEmail) {
              foundUser = user;
              foundEnterpriseId = enterpriseId;
              break;
            }
          }
          if (foundUser) break;
        }
      }

      if (!foundUser) {
        // Don't reveal if email exists (security best practice)
        return res.status(200).json({
          success: true,
          message: 'If this email is registered, you will receive a password reset link.',
        });
      }

      // Get enterprise details
      const enterpriseSnapshot = await db.ref(`enterprises/${foundEnterpriseId}`).once('value');
      const enterpriseData = enterpriseSnapshot.val();

      // Generate reset token
      const resetToken = generateResetToken();
      const tokenExpiry = Date.now() + (60 * 60 * 1000); // 1 hour expiry

      // Store reset token in database
      await db.ref(`password_reset_tokens/${encodedEmail}`).set({
        token: resetToken,
        expiry: tokenExpiry,
        enterprise_id: foundEnterpriseId,
        created_at: Date.now(),
      });

      // Send email with reset token
      const transporter = getTransporter();
      const appName = getAppName();

      const mailOptions = {
        from: `"${appName}" <${getFromEmail()}>`,
        to: normalizedEmail,
        subject: `Password Reset - ${appName}`,
        html: `
          <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
            <h2 style="color: #333;">Password Reset Request</h2>
            <p>Hello ${foundUser.user_name || 'User'},</p>
            <p>We received a request to reset your password for your ${appName} Enterprise account.</p>

            <div style="background-color: #f5f5f5; padding: 15px; border-radius: 5px; margin: 20px 0;">
              <p style="margin: 5px 0;"><strong>Your Reset Code:</strong></p>
              <p style="font-size: 24px; font-weight: bold; color: #007bff; letter-spacing: 2px;">${resetToken.substring(0, 8).toUpperCase()}</p>
            </div>

            <p><strong>Account Details:</strong></p>
            <ul>
              <li>Organization: ${enterpriseData?.enterprise_name || 'N/A'}</li>
              <li>Enterprise ID: ${enterpriseData?.unique_enterprise_id || 'N/A'}</li>
              <li>Your Name: ${foundUser.user_name || 'N/A'}</li>
              <li>User Type: ${foundUser.user_type || 'N/A'}</li>
            </ul>

            <p>Enter this code in the app to reset your password. This code will expire in 1 hour.</p>

            <p>If you didn't request this password reset, please ignore this email or contact support if you have concerns.</p>

            <hr style="border: 1px solid #eee; margin: 20px 0;">
            <p style="color: #666; font-size: 12px;">This is an automated message from ${appName}. Please do not reply to this email.</p>
          </div>
        `,
        text: `
Password Reset Request for ${appName}

Hello ${foundUser.user_name || 'User'},

Your Reset Code: ${resetToken.substring(0, 8).toUpperCase()}

Account Details:
- Organization: ${enterpriseData?.enterprise_name || 'N/A'}
- Enterprise ID: ${enterpriseData?.unique_enterprise_id || 'N/A'}
- Your Name: ${foundUser.user_name || 'N/A'}
- User Type: ${foundUser.user_type || 'N/A'}

Enter this code in the app to reset your password. This code will expire in 1 hour.

If you didn't request this password reset, please ignore this email.
        `,
      };

      await transporter.sendMail(mailOptions);

      return res.status(200).json({
        success: true,
        message: 'If this email is registered, you will receive a password reset link.',
      });

    } catch (error) {
      console.error('Password reset request error:', error);
      return res.status(500).json({success: false, message: 'An error occurred. Please try again.'});
    }
  });
});

/**
 * Verify Reset Token
 * Checks if the token is valid and not expired
 */
exports.verifyResetToken = functions.https.onRequest((req, res) => {
  cors(req, res, async () => {
    if (req.method !== 'POST') {
      return res.status(405).json({success: false, message: 'Method not allowed'});
    }

    try {
      const {email, token} = req.body;

      if (!email || !token) {
        return res.status(400).json({success: false, message: 'Email and token are required'});
      }

      const normalizedEmail = email.trim().toLowerCase();
      const encodedEmail = encodeEmail(normalizedEmail);
      const normalizedToken = token.trim().toUpperCase();

      // Get stored token
      const tokenSnapshot = await db.ref(`password_reset_tokens/${encodedEmail}`).once('value');
      const tokenData = tokenSnapshot.val();

      if (!tokenData) {
        return res.status(400).json({success: false, message: 'Invalid or expired token'});
      }

      // Check if token matches (compare first 8 characters, case-insensitive)
      const storedTokenPrefix = tokenData.token.substring(0, 8).toUpperCase();
      if (storedTokenPrefix !== normalizedToken) {
        return res.status(400).json({success: false, message: 'Invalid token'});
      }

      // Check expiry
      if (Date.now() > tokenData.expiry) {
        await db.ref(`password_reset_tokens/${encodedEmail}`).remove();
        return res.status(400).json({success: false, message: 'Token has expired'});
      }

      return res.status(200).json({
        success: true,
        message: 'Token verified successfully',
        enterprise_id: tokenData.enterprise_id,
      });

    } catch (error) {
      console.error('Token verification error:', error);
      return res.status(500).json({success: false, message: 'An error occurred'});
    }
  });
});

/**
 * Reset Password
 * Validates token and updates password
 */
exports.resetPassword = functions.https.onRequest((req, res) => {
  cors(req, res, async () => {
    if (req.method !== 'POST') {
      return res.status(405).json({success: false, message: 'Method not allowed'});
    }

    try {
      const {email, token, newPassword} = req.body;

      if (!email || !token || !newPassword) {
        return res.status(400).json({success: false, message: 'Email, token, and new password are required'});
      }

      if (newPassword.length < 6) {
        return res.status(400).json({success: false, message: 'Password must be at least 6 characters'});
      }

      const normalizedEmail = email.trim().toLowerCase();
      const encodedEmail = encodeEmail(normalizedEmail);
      const normalizedToken = token.trim().toUpperCase();

      // Get stored token
      const tokenSnapshot = await db.ref(`password_reset_tokens/${encodedEmail}`).once('value');
      const tokenData = tokenSnapshot.val();

      if (!tokenData) {
        return res.status(400).json({success: false, message: 'Invalid or expired token'});
      }

      // Verify token
      const storedTokenPrefix = tokenData.token.substring(0, 8).toUpperCase();
      if (storedTokenPrefix !== normalizedToken) {
        return res.status(400).json({success: false, message: 'Invalid token'});
      }

      // Check expiry
      if (Date.now() > tokenData.expiry) {
        await db.ref(`password_reset_tokens/${encodedEmail}`).remove();
        return res.status(400).json({success: false, message: 'Token has expired'});
      }

      // BOC: Fix for GitHub Issue #21 - Use bcrypt for new passwords
      // BY: Claude Code on 29-12-2025
      // Hash new password with bcrypt (secure hashing)
      const hashedPassword = generateBcryptHash(newPassword);
      // EOC: Fix for GitHub Issue #21

      // Update user's password
      const enterpriseId = tokenData.enterprise_id;
      await db.ref(`users/${enterpriseId}/${encodedEmail}/password`).set(hashedPassword);
      await db.ref(`users/${enterpriseId}/${encodedEmail}/modified_date`).set(new Date().toISOString());

      // Delete the reset token
      await db.ref(`password_reset_tokens/${encodedEmail}`).remove();

      return res.status(200).json({
        success: true,
        message: 'Password reset successfully',
      });

    } catch (error) {
      console.error('Password reset error:', error);
      return res.status(500).json({success: false, message: 'An error occurred'});
    }
  });
});

/**
 * Get Account Info
 * Returns organization and account details for a given email
 */
exports.getAccountInfo = functions.https.onRequest((req, res) => {
  cors(req, res, async () => {
    if (req.method !== 'POST') {
      return res.status(405).json({success: false, message: 'Method not allowed'});
    }

    try {
      const {email} = req.body;

      if (!email) {
        return res.status(400).json({success: false, message: 'Email is required'});
      }

      const normalizedEmail = email.trim().toLowerCase();

      // Search for user across all enterprises
      const usersSnapshot = await db.ref('users').once('value');
      const usersData = usersSnapshot.val();

      const accounts = [];

      if (usersData) {
        for (const enterpriseId in usersData) {
          const enterpriseUsers = usersData[enterpriseId];
          for (const userId in enterpriseUsers) {
            const user = enterpriseUsers[userId];
            if (user.email_id && user.email_id.toLowerCase() === normalizedEmail) {
              // Get enterprise details
              const enterpriseSnapshot = await db.ref(`enterprises/${enterpriseId}`).once('value');
              const enterprise = enterpriseSnapshot.val();

              accounts.push({
                enterprise_name: enterprise?.enterprise_name || 'Unknown',
                enterprise_id: enterprise?.unique_enterprise_id || 'Unknown',
                user_name: user.user_name || 'Unknown',
                user_type: user.user_type || 'Unknown',
                owner_name: enterprise?.owner_name || 'Unknown',
              });
            }
          }
        }
      }

      if (accounts.length === 0) {
        return res.status(404).json({success: false, message: 'No accounts found for this email'});
      }

      return res.status(200).json({
        success: true,
        accounts: accounts,
      });

    } catch (error) {
      console.error('Get account info error:', error);
      return res.status(500).json({success: false, message: 'An error occurred'});
    }
  });
});
