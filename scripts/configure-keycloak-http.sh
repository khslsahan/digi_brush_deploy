#!/bin/bash

# Script to configure Keycloak for HTTP access in development
# This script sets the master realm to allow HTTP connections

set -e

KEYCLOAK_URL="http://localhost:8080"
ADMIN_USER="${KEYCLOAK_ADMIN_USER:-admin}"
ADMIN_PASSWORD="${KEYCLOAK_ADMIN_PASSWORD:-admin123}"
REALM="master"

echo "Configuring Keycloak for HTTP access..."

# Wait for Keycloak to be ready
echo "Waiting for Keycloak to be ready..."
until curl -f -s "$KEYCLOAK_URL/health" > /dev/null 2>&1; do
    echo "Waiting for Keycloak to start..."
    sleep 5
done

echo "Keycloak is ready. Configuring realm settings..."

# Get admin token
echo "Getting admin token..."
TOKEN=$(curl -s -X POST "$KEYCLOAK_URL/realms/master/protocol/openid-connect/token" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "username=$ADMIN_USER" \
    -d "password=$ADMIN_PASSWORD" \
    -d "grant_type=password" \
    -d "client_id=admin-cli" | jq -r '.access_token')

if [ "$TOKEN" = "null" ] || [ -z "$TOKEN" ]; then
    echo "Failed to get admin token. Please check your credentials."
    exit 1
fi

echo "Admin token obtained successfully."

# Update realm SSL requirement to NONE
echo "Updating realm SSL requirement to NONE..."
curl -s -X PUT "$KEYCLOAK_URL/admin/realms/$REALM" \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d '{
        "sslRequired": "none",
        "enabled": true
    }' > /dev/null

if [ $? -eq 0 ]; then
    echo "✅ Successfully configured Keycloak for HTTP access!"
    echo "You can now access Keycloak at: $KEYCLOAK_URL"
    echo "Admin console: $KEYCLOAK_URL/admin"
else
    echo "❌ Failed to update realm settings."
    exit 1
fi

echo "Configuration complete!"
