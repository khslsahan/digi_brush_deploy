# Directory Structure Reference

This document outlines the correct directory structure for the Keycloak + PostgreSQL deployment.

## Required Directory Structure

```
/mavrick/
├── digiBrush/
│   ├── deployment/                    # Main deployment directory
│   │   ├── docker-compose.yml        # Docker Compose configuration
│   │   ├── .env                      # Environment variables (created from env.example)
│   │   ├── env.example               # Environment template
│   │   ├── setup.sh                  # Automated setup script
│   │   ├── init-scripts/             # Database initialization scripts
│   │   │   └── 01-init-db.sql       # PostgreSQL initialization
│   │   └── scripts/                  # Management scripts
│   │       ├── backup.sh            # Database backup script
│   │       ├── restore.sh           # Database restore script
│   │       ├── health-check.sh      # Service health monitoring
│   │       └── ssl-setup.sh         # SSL certificate setup
│   ├── volumes/                      # Docker volume data (persistent storage)
│   │   ├── postgres/                # PostgreSQL data
│   │   │   └── data/                # PostgreSQL database files
│   │   └── pgadmin/                 # pgAdmin data
│   │       └── data/                # pgAdmin configuration and data
│   └── backups/                      # Database backups directory
│       └── (backup files stored here)
```

## Directory Creation Commands

To create the required directory structure on your VM:

```bash
# Create the main directory structure
sudo mkdir -p /mavrick/digiBrush/deployment
sudo mkdir -p /mavrick/digiBrush/volumes/postgres/data
sudo mkdir -p /mavrick/digiBrush/volumes/pgadmin/data
sudo mkdir -p /mavrick/digiBrush/backups

# Set proper ownership
sudo chown -R $USER:$USER /mavrick

# Verify the structure
tree /mavrick/digiBrush
```

## File Upload Commands

To upload files to the correct locations:

```bash
# Upload main configuration files
scp -i your-key.pem docker-compose.yml username@your-vm-ip:/mavrick/digiBrush/deployment/
scp -i your-key.pem env.example username@your-vm-ip:/mavrick/digiBrush/deployment/
scp -i your-key.pem setup.sh username@your-vm-ip:/mavrick/digiBrush/deployment/

# Upload directories
scp -i your-key.pem -r init-scripts/ username@your-vm-ip:/mavrick/digiBrush/deployment/
scp -i your-key.pem -r scripts/ username@your-vm-ip:/mavrick/digiBrush/deployment/
```

## Important Notes

1. **Permissions**: The `/mavrick` directory should be owned by your user account
2. **Backups**: Database backups are stored in `/mavrick/digiBrush/backups/`
3. **Data Persistence**: Docker volumes are mapped to `/mavrick/digiBrush/volumes/`
4. **Network**: Services use the `digi-brush-network` Docker network
5. **Scripts**: All management scripts are located in the `scripts/` directory
6. **Configuration**: Environment variables are in the `.env` file (created from `env.example`)

## Working Directory

All commands should be run from the deployment directory:

```bash
cd /mavrick/digiBrush/deployment
```

## Verification

To verify the directory structure is correct:

```bash
# Check directory structure
ls -la /mavrick/digiBrush/deployment/

# Check volumes directory
ls -la /mavrick/digiBrush/volumes/

# Check ownership
ls -la /mavrick/

# Verify all required files are present
ls -la /mavrick/digiBrush/deployment/scripts/
ls -la /mavrick/digiBrush/deployment/init-scripts/
```
