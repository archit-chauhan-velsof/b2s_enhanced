#!/bin/bash
# Firebase RTDB Import Script
# This script imports a JSON backup into a Firebase Realtime Database
#
# Usage:
#   ./import_firebase.sh <database_url> <backup_file>
#
# Example:
#   ./import_firebase.sh https://test-project.firebaseio.com backups/production_backup_20251228.json
#
# WARNING: This will OVERWRITE all data in the target database!

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Firebase RTDB Import Tool${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Check arguments
if [ -z "$1" ] || [ -z "$2" ]; then
    echo -e "${YELLOW}Usage: ./import_firebase.sh <database_url> <backup_file>${NC}"
    echo ""
    echo "Example:"
    echo "  ./import_firebase.sh https://test-project.firebaseio.com backups/backup.json"
    echo ""
    exit 1
fi

DATABASE_URL="$1"
BACKUP_FILE="$2"

# Remove trailing slash if present
DATABASE_URL="${DATABASE_URL%/}"

# Validate URL format
if [[ ! "$DATABASE_URL" =~ ^https://.*\.firebaseio\.com$ ]]; then
    echo -e "${RED}Error: Invalid database URL format${NC}"
    echo "URL should be in format: https://your-project.firebaseio.com"
    exit 1
fi

# Check if backup file exists
if [ ! -f "$BACKUP_FILE" ]; then
    echo -e "${RED}Error: Backup file not found: $BACKUP_FILE${NC}"
    exit 1
fi

# Show file info
FILE_SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
echo -e "Target Database: ${YELLOW}$DATABASE_URL${NC}"
echo -e "Backup File:     ${YELLOW}$BACKUP_FILE${NC}"
echo -e "File Size:       ${YELLOW}$FILE_SIZE${NC}"
echo ""

# Confirm before proceeding
echo -e "${RED}WARNING: This will OVERWRITE ALL DATA in the target database!${NC}"
echo ""
read -p "Are you sure you want to continue? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Import cancelled."
    exit 0
fi

echo ""
echo "Importing data..."
echo ""

# Use curl to PUT the data
HTTP_RESPONSE=$(curl -s -w "\n%{http_code}" -X PUT \
    "${DATABASE_URL}/.json" \
    -d @"$BACKUP_FILE" \
    -H "Content-Type: application/json")

HTTP_CODE=$(echo "$HTTP_RESPONSE" | tail -n1)

if [ "$HTTP_CODE" = "200" ]; then
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}  Import Successful!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo -e "Data has been imported to: ${YELLOW}$DATABASE_URL${NC}"
    echo ""
else
    echo -e "${RED}Error: HTTP $HTTP_CODE${NC}"
    echo "$HTTP_RESPONSE" | sed '$d'
    echo ""
    echo "If you get a 401 Unauthorized error:"
    echo "  1. Temporarily set rules to: {\".read\": true, \".write\": true}"
    echo "  2. Run import again"
    echo "  3. Restore proper security rules"
    echo ""
    echo "Or use Firebase CLI:"
    echo "  firebase database:set / --project <project-id> --data \"$(cat $BACKUP_FILE)\""
    exit 1
fi
