#!/bin/bash
# Firebase RTDB Backup Script
# This script exports your Firebase Realtime Database to a JSON file
#
# Usage:
#   ./backup_firebase.sh <database_url> <backup_name>
#
# Example:
#   ./backup_firebase.sh https://your-project.firebaseio.com production_backup
#
# Prerequisites:
#   - Firebase CLI installed and logged in: firebase login
#   - OR use a service account token

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Timestamp for backup filename
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_DIR="$(dirname "$0")/backups"

# Create backup directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Firebase RTDB Backup Tool${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Check if database URL is provided
if [ -z "$1" ]; then
    echo -e "${YELLOW}Usage: ./backup_firebase.sh <database_url> [backup_name]${NC}"
    echo ""
    echo "You need to provide your Firebase Realtime Database URL."
    echo "Find it in Firebase Console -> Realtime Database -> Data tab"
    echo ""
    echo "Example URL formats:"
    echo "  - https://your-project-default-rtdb.firebaseio.com"
    echo "  - https://your-project.firebaseio.com"
    echo ""
    exit 1
fi

DATABASE_URL="$1"
BACKUP_NAME="${2:-backup}"

# Remove trailing slash if present
DATABASE_URL="${DATABASE_URL%/}"

# Validate URL format
if [[ ! "$DATABASE_URL" =~ ^https://.*\.firebaseio\.com$ ]]; then
    echo -e "${RED}Error: Invalid database URL format${NC}"
    echo "URL should be in format: https://your-project.firebaseio.com"
    exit 1
fi

BACKUP_FILE="${BACKUP_DIR}/${BACKUP_NAME}_${TIMESTAMP}.json"

echo -e "Database URL: ${YELLOW}$DATABASE_URL${NC}"
echo -e "Backup file:  ${YELLOW}$BACKUP_FILE${NC}"
echo ""

# Check if Firebase CLI is logged in
echo "Checking Firebase authentication..."
if ! firebase login:list 2>/dev/null | grep -q "@"; then
    echo -e "${YELLOW}Firebase CLI is not logged in.${NC}"
    echo ""
    echo "Option 1: Interactive login (requires browser)"
    echo "  Run: firebase login"
    echo ""
    echo "Option 2: CI token (for headless servers)"
    echo "  On a machine with browser, run: firebase login:ci"
    echo "  Copy the token and run: export FIREBASE_TOKEN=<your-token>"
    echo "  Then run this script again"
    echo ""

    # Try to export without auth (public data only)
    echo -e "${YELLOW}Attempting unauthenticated export (may fail for private data)...${NC}"
fi

echo ""
echo "Exporting database..."
echo ""

# Try REST API export first (works for databases with .read: true)
HTTP_RESPONSE=$(curl -s -w "\n%{http_code}" "${DATABASE_URL}/.json?print=pretty")
HTTP_CODE=$(echo "$HTTP_RESPONSE" | tail -n1)
HTTP_BODY=$(echo "$HTTP_RESPONSE" | sed '$d')

if [ "$HTTP_CODE" = "200" ]; then
    echo "$HTTP_BODY" > "$BACKUP_FILE"

    # Calculate file size
    FILE_SIZE=$(du -h "$BACKUP_FILE" | cut -f1)

    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}  Backup Successful!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo -e "File: ${YELLOW}$BACKUP_FILE${NC}"
    echo -e "Size: ${YELLOW}$FILE_SIZE${NC}"
    echo ""

    # Show data summary
    if command -v jq &> /dev/null; then
        echo "Data summary:"
        echo "$HTTP_BODY" | jq 'keys' 2>/dev/null || echo "(install jq for data summary)"
    fi

    echo ""
    echo -e "${GREEN}Backup complete!${NC}"
else
    echo -e "${RED}Error: HTTP $HTTP_CODE${NC}"
    echo "$HTTP_BODY"
    echo ""
    echo "This may be because:"
    echo "  1. The database requires authentication"
    echo "  2. The database URL is incorrect"
    echo "  3. Security rules don't allow reading root"
    echo ""
    echo "Try using Firebase CLI with authentication:"
    echo "  firebase database:get / --project <project-id> > backup.json"
    exit 1
fi
