# Keycloak + PostgreSQL Installation Guide for Google Cloud VM

This guide will help you set up Keycloak with PostgreSQL on your Google Cloud VM instance.

## Prerequisites

- Google Cloud VM instance running Debian 11 (bullseye) or Debian 12 (bookworm)
- VM with at least 2 CPU cores and 4GB RAM (recommended: 4 CPU cores, 8GB RAM)
- Root or sudo access to the VM
- Internet connection

## Step 0: Create Directory Structure

Before starting the installation, create the required directory structure:

```bash
# Create the main directory structure
sudo mkdir -p /mavrick/digiBrush/deployment
sudo mkdir -p /mavrick/digiBrush/volumes/postgres/data
sudo mkdir -p /mavrick/digiBrush/volumes/pgadmin/data
sudo mkdir -p /mavrick/digiBrush/backups

# Set proper ownership to your user
sudo chown -R $USER:$USER /mavrick

# Verify the directory structure
ls -la /mavrick/digiBrush/deployment
ls -la /mavrick/digiBrush/volumes
```

The directory structure should be:
```
/mavrick/
└── digiBrush/
    ├── deployment/
    │   ├── docker-compose.yml
    │   ├── env.example
    │   ├── setup.sh
    │   ├── init-scripts/
    │   └── scripts/
    ├── volumes/
    │   ├── postgres/
    │   │   └── data/
    │   └── pgadmin/
    │       └── data/
    └── backups/
```

## Step 1: Connect to Your VM

```bash
# Connect via SSH (replace with your VM's external IP)
gcloud compute ssh your-vm-instance-name --zone=your-zone

# Or use regular SSH
ssh -i your-key.pem username@your-vm-external-ip
```

## Step 2: Configure Firewall Rules

Before starting the services, configure your Google Cloud firewall:

1. Go to Google Cloud Console → VPC Network → Firewall
2. Create firewall rules for the following ports:
   - **Port 8080**: Keycloak HTTP (temporary for setup)
   - **Port 8443**: Keycloak HTTPS (for production)
   - **Port 5432**: PostgreSQL (restrict to internal networks only)
   - **Port 5050**: pgAdmin (optional, for database management)

### Create firewall rules via gcloud CLI:

```bash
# Allow Keycloak HTTP (temporary)
gcloud compute firewall-rules create keycloak-http \
    --allow tcp:8080 \
    --source-ranges 0.0.0.0/0 \
    --description "Keycloak HTTP access"

# Allow Keycloak HTTPS
gcloud compute firewall-rules create keycloak-https \
    --allow tcp:8443 \
    --source-ranges 0.0.0.0/0 \
    --description "Keycloak HTTPS access"

# Allow pgAdmin (optional)
gcloud compute firewall-rules create pgadmin \
    --allow tcp:5050 \
    --source-ranges 0.0.0.0/0 \
    --description "pgAdmin access"
```

## Step 3: Upload and Run Setup Script

### Option A: Using the provided setup script

1. Upload the files to your VM:
```bash
# From your local machine - upload to the correct directory structure
scp -i ~/.ssh/digi_brush docker-compose.yml digi_brush_user@your-vm-ip:/mavrick/digiBrush/deployment/
scp -i ~/.ssh/digi_brush env.example digi_brush_user@your-vm-ip:/mavrick/digiBrush/deployment/
scp -i ~/.ssh/digi_brush setup.sh digi_brush_user@your-vm-ip:/mavrick/digiBrush/deployment/
scp -i ~/.ssh/digi_brush -r init-scripts/ digi_brush_user@your-vm-ip:/mavrick/digiBrush/deployment/
scp -i ~/.ssh/digi_brush -r scripts/ digi_brush_user@your-vm-ip:/mavrick/digiBrush/deployment/

# Quick command to copy just the env.example file:
scp -i ~/.ssh/digi_brush env.example digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/
```

2. Connect to your VM and run the setup:
```bash
ssh -i ~/.ssh/digi_brush digi_brush_user@your-vm-ip
cd /mavrick/digiBrush/deployment
chmod +x setup.sh
./setup.sh
```

### Option B: Manual installation

If you prefer to install manually, follow these steps:

1. **Update system packages:**
```bash
sudo apt-get update -y
sudo apt-get upgrade -y
```

2. **Install Docker:**
```bash
# Install required packages
sudo apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release

# Add Docker's official GPG key
curl -fsSL https://download.docker.com/linux/debian/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

# Add Docker repository for Debian
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/debian $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Update package list and install Docker
sudo apt-get update -y
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

# Add user to docker group
sudo usermod -aG docker $USER
```

3. **Install Docker Compose:**
```bash
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
```

4. **Log out and log back in** for Docker group changes to take effect.

## Step 4: Configure Environment

1. **Create environment file:**
```bash
cd /mavrick/digiBrush/deployment
cp env.example .env
```

2. **Edit the .env file with your configuration:**
```bash
nano .env
```

Update the following values:
- `POSTGRES_PASSWORD`: Strong password for PostgreSQL
- `KEYCLOAK_ADMIN_PASSWORD`: Strong password for Keycloak admin
- `KEYCLOAK_HOSTNAME`: Your VM's external IP address
- `PGADMIN_EMAIL` and `PGADMIN_PASSWORD`: For pgAdmin access

## Step 5: Start Services

```bash
# Start all services
docker-compose up -d

# Check service status
docker-compose ps

# View logs
docker-compose logs -f keycloak
docker-compose logs -f postgres
```

## Step 6: Configure Keycloak for HTTP Access

**Important**: By default, Keycloak 26.0.7 requires HTTPS. For development, you need to configure it to allow HTTP access.

### Option A: Complete Reset (Recommended for Development)

If this is a fresh installation or you can reset the data:

1. **Stop and remove all data:**
```bash
docker-compose down -v
```

2. **Remove volume data:**
```bash
sudo rm -rf /mavrick/digiBrush/volumes/postgres/data/*
sudo rm -rf /mavrick/digiBrush/volumes/pgadmin/data/*
```

3. **Start fresh with HTTP configuration:**
```bash
docker-compose up -d
```

4. **Wait for Keycloak to initialize (3-5 minutes):**
```bash
docker-compose logs -f keycloak
```

### Option B: Database-Level Fix (If you want to keep existing data)

If you have existing data and want to keep it:

1. **Connect to PostgreSQL:**
```bash
docker exec -it keycloak-postgres psql -U keycloak -d keycloak
```

2. **Update realm SSL requirement:**
```sql
UPDATE realm SET ssl_required = 'NONE' WHERE name = 'master';
\q
```

3. **Restart Keycloak:**
```bash
docker-compose restart keycloak
```

### Option C: Using Keycloak Admin CLI

1. **Access Keycloak container:**
```bash
docker exec -it keycloak-server /bin/bash
```

2. **Navigate to bin directory:**
```bash
cd /opt/keycloak/bin
```

3. **Configure credentials:**
```bash
./kcadm.sh config credentials --server http://localhost:8080 --realm master --user admin
```

4. **Update realm SSL setting:**
```bash
./kcadm.sh update realms/master -s sslRequired=NONE
```

5. **Exit container:**
```bash
exit
```

## Step 7: Access Keycloak

1. **Get your VM's external IP:**
```bash
curl ifconfig.me
```

2. **Access Keycloak Admin Console:**
   - URL: `http://your-vm-external-ip:8080`
   - Username: `admin` (or as configured in .env)
   - Password: (as configured in .env)

3. **First-time setup:**
   - Log in with admin credentials
   - Create a new realm for your application
   - Configure clients, users, and roles as needed

4. **Verify HTTP access is working:**
   - You should be able to access the admin console without HTTPS errors
   - The "HTTPS required" error should be resolved

## Step 8: Production Configuration

### SSL/HTTPS Setup

For production, you should set up SSL certificates:

1. **Using Let's Encrypt (recommended):**
```bash
# Install certbot
sudo apt-get install -y certbot

# Get SSL certificate
sudo certbot certonly --standalone -d your-domain.com

# Update docker-compose.yml to use SSL certificates
```

2. **Update docker-compose.yml for HTTPS:**
```yaml
keycloak:
  environment:
    KC_HOSTNAME_STRICT_HTTPS: true
    KC_HTTP_ENABLED: false
    KC_HOSTNAME_PORT: 443
  volumes:
    - /etc/letsencrypt/live/your-domain.com/fullchain.pem:/etc/x509/tls/tls.crt
    - /etc/letsencrypt/live/your-domain.com/privkey.pem:/etc/x509/tls/tls.key
```

### Database Backup

Set up regular backups for PostgreSQL:

```bash
# Create backup script
cat > /mavrick/digiBrush/deployment/backup-db.sh << 'EOF'
#!/bin/bash
BACKUP_DIR="/mavrick/digiBrush/backups"
DATE=$(date +%Y%m%d_%H%M%S)
mkdir -p $BACKUP_DIR

docker-compose exec -T postgres pg_dump -U keycloak keycloak > $BACKUP_DIR/keycloak_backup_$DATE.sql
echo "Backup completed: $BACKUP_DIR/keycloak_backup_$DATE.sql"
EOF

chmod +x /mavrick/digiBrush/deployment/backup-db.sh

# Add to crontab for daily backups
(crontab -l 2>/dev/null; echo "0 2 * * * /mavrick/digiBrush/deployment/backup-db.sh") | crontab -
```

## Troubleshooting

### Common Issues

1. **Docker repository 404 error (Ubuntu vs Debian):**
```bash
# If you get "404 Not Found" error when installing Docker, you likely have Ubuntu repository on Debian
# Remove incorrect repository
sudo rm -f /etc/apt/sources.list.d/docker.list

# Add correct Debian repository
curl -fsSL https://download.docker.com/linux/debian/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/debian $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Update and install
sudo apt-get update -y
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
```

2. **Port already in use:**
```bash
# Check what's using the port
sudo netstat -tulpn | grep :8080
sudo lsof -i :8080

# Kill the process
sudo kill -9 <PID>
```

3. **Docker permission denied:**
```bash
# Add user to docker group and restart
sudo usermod -aG docker $USER
# Log out and log back in
```

4. **Keycloak not starting:**
```bash
# Check logs
docker-compose logs keycloak

# Check database connection
docker-compose exec postgres psql -U keycloak -d keycloak -c "SELECT 1;"
```

5. **"HTTPS required" error:**
```bash
# This happens when Keycloak realm still requires SSL
# Use one of the solutions from Step 6 above

# Quick database fix:
docker exec -it keycloak-postgres psql -U keycloak -d keycloak -c "UPDATE realm SET ssl_required = 'NONE' WHERE name = 'master';"
docker-compose restart keycloak
```

6. **Memory issues:**
```bash
# Check memory usage
free -h
docker stats

# Increase swap if needed
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
```

7. **Directory permission issues:**
```bash
# Fix ownership of the mavrick directory
sudo chown -R $USER:$USER /mavrick

# Ensure proper permissions
chmod -R 755 /mavrick/digiBrush/deployment
```

### Useful Commands

```bash
# View all running containers
docker ps

# View logs for specific service
docker-compose logs -f keycloak
docker-compose logs -f postgres

# Restart a specific service
docker-compose restart keycloak

# Stop all services
docker-compose down

# Start services in background
docker-compose up -d

# Update services
docker-compose pull
docker-compose up -d

# Remove all data (WARNING: This will delete all data)
docker-compose down -v

# Navigate to project directory
cd /mavrick/digiBrush/deployment

# Check directory structure
tree /mavrick/digiBrush/deployment
```

## Security Considerations

1. **Change default passwords** immediately
2. **Use strong passwords** (minimum 12 characters)
3. **Enable HTTPS** for production
4. **Restrict database access** to internal networks only
5. **Regular security updates** for the VM and containers
6. **Monitor logs** for suspicious activity
7. **Backup regularly** and test restore procedures
8. **Secure directory permissions** for /mavrick directory

## Directory Structure Reference

After successful installation, your directory structure should look like:

```
/mavrick/
├── digiBrush/
│   ├── deployment/
│   │   ├── docker-compose.yml
│   │   ├── .env
│   │   ├── env.example
│   │   ├── setup.sh
│   │   ├── init-scripts/
│   │   │   └── 01-init-db.sql
│   │   └── scripts/
│   │       ├── backup.sh
│   │       ├── restore.sh
│   │       ├── health-check.sh
│   │       └── ssl-setup.sh
│   ├── volumes/
│   │   ├── postgres/
│   │   │   └── data/          # PostgreSQL data files
│   │   └── pgadmin/
│   │       └── data/          # pgAdmin configuration and data
│   └── backups/
│       └── (backup files will be stored here)
```

## Next Steps

1. Configure your application to use Keycloak for authentication
2. Set up monitoring and logging
3. Configure SSL certificates
4. Set up automated backups
5. Review and implement security best practices

## Support

If you encounter issues:
1. Check the logs: `docker-compose logs -f`
2. Verify firewall rules
3. Check VM resources (CPU, memory, disk)
4. Verify directory permissions: `ls -la /mavrick/digiBrush/deployment`
5. Review Keycloak documentation: https://www.keycloak.org/documentation
