#!/bin/bash

# Keycloak + PostgreSQL Restore Script
# This script restores Keycloak from backup files

set -e

# Configuration
BACKUP_DIR="/mavrick/digiBrush/backups"
PROJECT_DIR="/mavrick/digiBrush/deployment"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to show usage
show_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -d, --date DATE     Restore from backup with specific date (YYYYMMDD_HHMMSS)"
    echo "  -l, --list          List available backups"
    echo "  -h, --help          Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 --list                                    # List available backups"
    echo "  $0 --date 20231201_143000                   # Restore from specific backup"
    echo "  $0                                          # Interactive restore"
}

# Function to list available backups
list_backups() {
    print_status "Available backups:"
    echo ""
    if [ -d "$BACKUP_DIR" ]; then
        ls -la $BACKUP_DIR/*.sql 2>/dev/null | while read line; do
            echo "  $(basename $(echo $line | awk '{print $9}')) - $(echo $line | awk '{print $5}') bytes - $(echo $line | awk '{print $6, $7, $8}')"
        done
    else
        print_warning "No backup directory found: $BACKUP_DIR"
    fi
}

# Function to restore database
restore_database() {
    local backup_file=$1
    
    print_status "Stopping services..."
    cd $PROJECT_DIR
    docker-compose down
    
    print_status "Starting PostgreSQL only..."
    docker-compose up -d postgres
    
    # Wait for PostgreSQL to be ready
    print_status "Waiting for PostgreSQL to be ready..."
    sleep 30
    
    # Check if database exists, if not create it
    print_status "Preparing database for restore..."
    docker-compose exec -T postgres psql -U keycloak -c "DROP DATABASE IF EXISTS keycloak;"
    docker-compose exec -T postgres psql -U keycloak -c "CREATE DATABASE keycloak;"
    
    # Restore database
    print_status "Restoring database from $backup_file..."
    docker-compose exec -T postgres psql -U keycloak -d keycloak < $backup_file
    
    print_success "Database restored successfully!"
    
    # Start all services
    print_status "Starting all services..."
    docker-compose up -d
    
    print_success "All services started successfully!"
}

# Function to restore configuration
restore_configuration() {
    local config_file=$1
    
    if [ -f "$config_file" ]; then
        print_status "Restoring configuration from $config_file..."
        tar -xzf $config_file -C $PROJECT_DIR/
        print_success "Configuration restored successfully!"
    else
        print_warning "Configuration file not found: $config_file"
    fi
}

# Parse command line arguments
RESTORE_DATE=""
LIST_ONLY=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -d|--date)
            RESTORE_DATE="$2"
            shift 2
            ;;
        -l|--list)
            LIST_ONLY=true
            shift
            ;;
        -h|--help)
            show_usage
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
    esac
done

# List backups if requested
if [ "$LIST_ONLY" = true ]; then
    list_backups
    exit 0
fi

# Interactive restore if no date specified
if [ -z "$RESTORE_DATE" ]; then
    print_status "Interactive restore mode"
    list_backups
    echo ""
    read -p "Enter backup date (YYYYMMDD_HHMMSS) or 'q' to quit: " RESTORE_DATE
    
    if [ "$RESTORE_DATE" = "q" ]; then
        print_status "Restore cancelled"
        exit 0
    fi
fi

# Validate backup file exists
BACKUP_FILE="$BACKUP_DIR/keycloak_db_backup_$RESTORE_DATE.sql"
if [ ! -f "$BACKUP_FILE" ]; then
    print_error "Backup file not found: $BACKUP_FILE"
    print_status "Available backups:"
    list_backups
    exit 1
fi

# Confirm restore
print_warning "WARNING: This will replace the current Keycloak database!"
print_warning "Make sure you have a current backup before proceeding."
echo ""
read -p "Are you sure you want to continue? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    print_status "Restore cancelled"
    exit 0
fi

# Create current backup before restore
print_status "Creating current backup before restore..."
mkdir -p $BACKUP_DIR
CURRENT_DATE=$(date +%Y%m%d_%H%M%S)
cd $PROJECT_DIR
docker-compose exec -T postgres pg_dump -U keycloak keycloak > $BACKUP_DIR/keycloak_db_backup_before_restore_$CURRENT_DATE.sql
print_success "Current backup created: keycloak_db_backup_before_restore_$CURRENT_DATE.sql"

# Restore database
restore_database $BACKUP_FILE

# Restore configuration if available
CONFIG_FILE="$BACKUP_DIR/keycloak_config_backup_$RESTORE_DATE.tar.gz"
restore_configuration $CONFIG_FILE

print_success "🎉 Restore completed successfully!"
print_status "Keycloak should now be accessible at: http://your-vm-ip:8080"
