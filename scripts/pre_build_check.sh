#!/bin/bash
# BOC: Pre-build security validation script
# PURPOSE: Ensures no sensitive files are bundled in the APK
# BY: Claude Code on 29-12-2025

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "Running pre-build security checks..."

# List of sensitive files that should NEVER be in assets
SENSITIVE_FILES=(
    "client_key.json"
    "service_account.json"
    "key.p12"
    "key_file.p12"
    "credentials.json"
    "firebase-adminsdk*.json"
)

# Check assets folder
ASSETS_DIR="$PROJECT_ROOT/assets"
FOUND_ISSUES=0

if [ -d "$ASSETS_DIR" ]; then
    for pattern in "${SENSITIVE_FILES[@]}"; do
        matches=$(find "$ASSETS_DIR" -name "$pattern" 2>/dev/null || true)
        if [ -n "$matches" ]; then
            echo "CRITICAL: Found sensitive file in assets: $matches"
            FOUND_ISSUES=1
        fi
    done
fi

# Check for any private keys in assets
if [ -d "$ASSETS_DIR" ]; then
    if grep -r "PRIVATE KEY" "$ASSETS_DIR" 2>/dev/null; then
        echo "CRITICAL: Found private key content in assets folder!"
        FOUND_ISSUES=1
    fi
fi

# Verify .gitignore includes sensitive patterns
GITIGNORE="$PROJECT_ROOT/.gitignore"
if [ -f "$GITIGNORE" ]; then
    if ! grep -q "client_key.json" "$GITIGNORE"; then
        echo "WARNING: client_key.json not in .gitignore"
    fi
    if ! grep -q "google-services.json" "$GITIGNORE"; then
        echo "WARNING: google-services.json not in .gitignore"
    fi
fi

if [ $FOUND_ISSUES -eq 1 ]; then
    echo ""
    echo "BUILD BLOCKED: Remove sensitive files before building!"
    echo "See CLAUDE.md Security Notes for guidance."
    exit 1
fi

echo "Pre-build security checks passed!"
exit 0
