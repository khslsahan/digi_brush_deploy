#!/bin/bash

# Keycloak + PostgreSQL Backup Script
# This script creates backups of both Keycloak configuration and PostgreSQL data

set -e

# Configuration
BACKUP_DIR="/mavrick/digiBrush/backups"
DATE=$(date +%Y%m%d_%H%M%S)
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

# Create backup directory
mkdir -p $BACKUP_DIR

print_status "Starting backup process..."

# Change to project directory
cd $PROJECT_DIR

# Check if services are running
if ! docker-compose ps | grep -q "Up"; then
    print_warning "Services are not running. Starting services..."
    docker-compose up -d
    sleep 30
fi

# Backup PostgreSQL database
print_status "Backing up PostgreSQL database..."
docker-compose exec -T postgres pg_dump -U keycloak keycloak > $BACKUP_DIR/keycloak_db_backup_$DATE.sql
print_success "Database backup completed: keycloak_db_backup_$DATE.sql"

# Backup Keycloak configuration (if using file-based configuration)
if [ -d "keycloak-config" ]; then
    print_status "Backing up Keycloak configuration..."
    tar -czf $BACKUP_DIR/keycloak_config_backup_$DATE.tar.gz keycloak-config/
    print_success "Configuration backup completed: keycloak_config_backup_$DATE.tar.gz"
fi

# Backup Docker Compose files
print_status "Backing up Docker Compose configuration..."
cp docker-compose.yml $BACKUP_DIR/docker-compose_$DATE.yml
cp .env $BACKUP_DIR/env_$DATE.env 2>/dev/null || print_warning "No .env file found"
print_success "Docker Compose backup completed"

# Create backup summary
cat > $BACKUP_DIR/backup_summary_$DATE.txt << EOF
Keycloak + PostgreSQL Backup Summary
====================================
Date: $(date)
Backup Directory: $BACKUP_DIR

Files Created:
- keycloak_db_backup_$DATE.sql (PostgreSQL database)
- docker-compose_$DATE.yml (Docker Compose configuration)
- env_$DATE.env (Environment configuration)
- keycloak_config_backup_$DATE.tar.gz (Keycloak configuration, if exists)

Database Size: $(du -h $BACKUP_DIR/keycloak_db_backup_$DATE.sql | cut -f1)
Total Backup Size: $(du -sh $BACKUP_DIR | cut -f1)

Services Status:
$(docker-compose ps)
EOF

print_success "Backup summary created: backup_summary_$DATE.txt"

# Clean up old backups (keep last 7 days)
print_status "Cleaning up old backups (keeping last 7 days)..."
find $BACKUP_DIR -name "*.sql" -mtime +7 -delete
find $BACKUP_DIR -name "*.tar.gz" -mtime +7 -delete
find $BACKUP_DIR -name "*.yml" -mtime +7 -delete
find $BACKUP_DIR -name "*.env" -mtime +7 -delete
find $BACKUP_DIR -name "backup_summary_*.txt" -mtime +7 -delete

print_success "🎉 Backup completed successfully!"
echo "Backup location: $BACKUP_DIR"
echo "Total size: $(du -sh $BACKUP_DIR | cut -f1)"
