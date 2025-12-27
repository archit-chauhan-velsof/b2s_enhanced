# Firebase Cloud Functions - Password Reset

## Setup Instructions

### 1. Prerequisites
- Node.js 18+
- Firebase CLI installed: `npm install -g firebase-tools`
- Firebase project with Realtime Database enabled

### 2. Initialize Firebase Project
```bash
cd firebase
firebase login
firebase init
# Select: Functions (existing project)
# Select your Firebase project
```

### 3. Install Dependencies
```bash
cd functions
npm install
```

### 4. Configure SMTP (Mailgun or any SMTP provider)

Set environment variables using Firebase config:

```bash
# For Mailgun
firebase functions:config:set smtp.host="smtp.mailgun.org"
firebase functions:config:set smtp.port="587"
firebase functions:config:set smtp.user="postmaster@mg.yourdomain.com"
firebase functions:config:set smtp.pass="your-mailgun-api-key"
firebase functions:config:set smtp.from="noreply@yourdomain.com"
firebase functions:config:set app.name="Barcode to Sheet"
```

#### To Switch SMTP Provider (e.g., to SendGrid):
```bash
firebase functions:config:set smtp.host="smtp.sendgrid.net"
firebase functions:config:set smtp.port="587"
firebase functions:config:set smtp.user="apikey"
firebase functions:config:set smtp.pass="your-sendgrid-api-key"
firebase functions:config:set smtp.from="noreply@yourdomain.com"
```

#### To Switch to Gmail SMTP:
```bash
firebase functions:config:set smtp.host="smtp.gmail.com"
firebase functions:config:set smtp.port="587"
firebase functions:config:set smtp.user="your-email@gmail.com"
firebase functions:config:set smtp.pass="your-app-password"
firebase functions:config:set smtp.from="your-email@gmail.com"
```

### 5. Deploy Functions
```bash
firebase deploy --only functions
```

### 6. Get Function URLs
After deployment, you'll get URLs like:
- `https://<region>-<project-id>.cloudfunctions.net/requestPasswordReset`
- `https://<region>-<project-id>.cloudfunctions.net/verifyResetToken`
- `https://<region>-<project-id>.cloudfunctions.net/resetPassword`
- `https://<region>-<project-id>.cloudfunctions.net/getAccountInfo`

Update these URLs in the Flutter app's `lib/common/api_constants.dart`.

## API Endpoints

### 1. Request Password Reset
**POST** `/requestPasswordReset`

Request:
```json
{
  "email": "user@example.com"
}
```

Response (always 200 for security):
```json
{
  "success": true,
  "message": "If this email is registered, you will receive a password reset link."
}
```

### 2. Verify Reset Token
**POST** `/verifyResetToken`

Request:
```json
{
  "email": "user@example.com",
  "token": "ABC12345"
}
```

Response:
```json
{
  "success": true,
  "message": "Token verified successfully",
  "enterprise_id": "firebase-enterprise-id"
}
```

### 3. Reset Password
**POST** `/resetPassword`

Request:
```json
{
  "email": "user@example.com",
  "token": "ABC12345",
  "newPassword": "newSecurePassword123"
}
```

Response:
```json
{
  "success": true,
  "message": "Password reset successfully"
}
```

### 4. Get Account Info
**POST** `/getAccountInfo`

Request:
```json
{
  "email": "user@example.com"
}
```

Response:
```json
{
  "success": true,
  "accounts": [
    {
      "enterprise_name": "Acme Corp",
      "enterprise_id": "acme-corp-123",
      "user_name": "John Doe",
      "user_type": "Admin",
      "owner_name": "John Doe"
    }
  ]
}
```

## Local Testing

```bash
cd functions
npm run serve
```

This starts the emulator at `http://localhost:5001/<project-id>/<region>/`

## Troubleshooting

### Email not sending
1. Check SMTP credentials: `firebase functions:config:get`
2. Verify Mailgun domain is verified
3. Check Firebase Functions logs: `firebase functions:log`

### Token expired error
- Tokens expire after 1 hour by default
- User needs to request a new reset code
