#!/bin/bash

# Script to configure Keycloak for HTTP access in development
# This script sets the master realm to allow HTTP connections

set -e

# Get IP from environment or use localhost
KEYCLOAK_IP="${KEYCLOAK_IP:-localhost}"
KEYCLOAK_URL="http://${KEYCLOAK_IP}:8080"
ADMIN_USER="${KEYCLOAK_ADMIN_USER:-admin}"
ADMIN_PASSWORD="${KEYCLOAK_ADMIN_PASSWORD:-admin123}"
REALM="master"
MAX_RETRIES=30
RETRY_COUNT=0

echo "Configuring Keycloak for HTTP access..."
echo "Keycloak URL: $KEYCLOAK_URL"

# Wait for Keycloak to be ready
echo "Waiting for Keycloak to be ready..."
while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    if curl -f -s "$KEYCLOAK_URL/health" > /dev/null 2>&1; then
        echo "Keycloak is ready!"
        break
    fi
    echo "Waiting for Keycloak to start... (attempt $((RETRY_COUNT + 1))/$MAX_RETRIES)"
    sleep 10
    RETRY_COUNT=$((RETRY_COUNT + 1))
done

if [ $RETRY_COUNT -eq $MAX_RETRIES ]; then
    echo "❌ Keycloak failed to start within expected time"
    exit 1
fi

echo "Configuring realm settings..."

# Get admin token
echo "Getting admin token..."
TOKEN_RESPONSE=$(curl -s -X POST "$KEYCLOAK_URL/realms/master/protocol/openid-connect/token" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "username=$ADMIN_USER" \
    -d "password=$ADMIN_PASSWORD" \
    -d "grant_type=password" \
    -d "client_id=admin-cli")

# Check if jq is available, if not use basic parsing
if command -v jq > /dev/null 2>&1; then
    TOKEN=$(echo "$TOKEN_RESPONSE" | jq -r '.access_token')
else
    TOKEN=$(echo "$TOKEN_RESPONSE" | grep -o '"access_token":"[^"]*"' | cut -d'"' -f4)
fi

if [ "$TOKEN" = "null" ] || [ -z "$TOKEN" ]; then
    echo "❌ Failed to get admin token. Response: $TOKEN_RESPONSE"
    echo "Please check your credentials in .env file"
    exit 1
fi

echo "✅ Admin token obtained successfully"

# Update realm SSL requirement to NONE
echo "Updating realm SSL requirement to NONE..."
UPDATE_RESPONSE=$(curl -s -w "\n%{http_code}" -X PUT "$KEYCLOAK_URL/admin/realms/$REALM" \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d '{
        "sslRequired": "none",
        "enabled": true
    }')

HTTP_CODE=$(echo "$UPDATE_RESPONSE" | tail -n1)
UPDATE_BODY=$(echo "$UPDATE_RESPONSE" | head -n -1)

if [ "$HTTP_CODE" = "204" ] || [ "$HTTP_CODE" = "200" ]; then
    echo "✅ Successfully configured Keycloak for HTTP access!"
    echo "You can now access Keycloak at: $KEYCLOAK_URL"
    echo "Admin console: $KEYCLOAK_URL/admin"
else
    echo "❌ Failed to update realm settings. HTTP Code: $HTTP_CODE"
    echo "Response: $UPDATE_BODY"
    exit 1
fi

echo "Configuration complete!"
