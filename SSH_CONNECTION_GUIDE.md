# SSH Connection and File Sharing Guide

This guide provides detailed instructions for connecting to your Google Cloud VM and managing files using the provided SSH keys.

## 🔑 SSH Key Information

- **Private Key**: `SSH-KEYS/digi_brush`
- **Public Key**: `SSH-KEYS/digi_brush.pub`
- **VM IP**: `34.131.243.168`
- **Username**: `digi_brush_user`

## 📋 Prerequisites

1. **SSH Client**: Ensure you have SSH client installed on your local machine
2. **Key Permissions**: Set proper permissions for the private key
3. **VM Access**: Ensure your VM is running and accessible

## 🔧 Initial Setup

### 1. Set Up SSH Key Permissions

```bash
# Navigate to the SSH-KEYS directory
cd /Users/sahanlakshitha/mavrick/Projects/Digi_Brush/Deployment/SSH-KEYS

# Set proper permissions for the private key (IMPORTANT!)
chmod 600 digi_brush

# Verify permissions
ls -la digi_brush
# Should show: -rw------- 1 user staff 2048 date digi_brush
```

### 2. Test SSH Connection

```bash
# Test connection to your VM
ssh -i ~/.ssh/digi_brush digi_brush_user@34.131.243.168

# If you get permission denied, try with verbose output
ssh -v -i ~/.ssh/digi_brush digi_brush_user@34.131.243.168
```

## 🚀 SSH Connection Commands

### Basic Connection
```bash
# Connect to VM using the private key
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168

# Or if you've copied the key to ~/.ssh/
ssh -i ~/.ssh/digi_brush digi_brush_user@34.131.243.168
```

### Connection with Port Forwarding (for local development)
```bash
# Forward local port 8080 to VM port 8080 (for Keycloak)
ssh -i SSH-KEYS/digi_brush -L 8080:localhost:8080 digi_brush_user@34.131.243.168

# Forward local port 5050 to VM port 5050 (for pgAdmin)
ssh -i SSH-KEYS/digi_brush -L 5050:localhost:5050 digi_brush_user@34.131.243.168

# Multiple port forwarding
ssh -i SSH-KEYS/digi_brush -L 8080:localhost:8080 -L 5050:localhost:5050 digi_brush_user@34.131.243.168
```

### Connection with X11 Forwarding (for GUI applications)
```bash
# Enable X11 forwarding for GUI applications
ssh -i SSH-KEYS/digi_brush -X digi_brush_user@34.131.243.168
```

## 📁 File Transfer Commands

### Upload Files to VM

#### Upload Single File
```bash
# Upload docker-compose.yml
scp -i SSH-KEYS/digi_brush docker-compose.yml digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/

# Upload environment file
scp -i SSH-KEYS/digi_brush env.example digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/

# Upload setup script
scp -i SSH-KEYS/digi_brush setup.sh digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/
```

#### Upload Directory
```bash
# Upload scripts directory
scp -i SSH-KEYS/digi_brush -r scripts/ digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/

# Upload init-scripts directory
scp -i SSH-KEYS/digi_brush -r init-scripts/ digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/

# Upload entire deployment directory
scp -i SSH-KEYS/digi_brush -r . digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/
```

### Download Files from VM

#### Download Single File
```bash
# Download a file from VM
scp -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/.env ./

# Download logs
scp -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168:/mavrick/digiBrush/backups/latest_backup.sql ./
```

#### Download Directory
```bash
# Download entire deployment directory
scp -i SSH-KEYS/digi_brush -r digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/ ./

# Download backups directory
scp -i SSH-KEYS/digi_brush -r digi_brush_user@34.131.243.168:/mavrick/digiBrush/backups/ ./
```

## 🔄 Complete Deployment Process

### Step 1: Create Directory Structure on VM
```bash
# Connect to VM
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168

# Create directories
sudo mkdir -p /mavrick/digiBrush/deployment
sudo mkdir -p /mavrick/digiBrush/volumes/postgres/data
sudo mkdir -p /mavrick/digiBrush/volumes/pgadmin/data
sudo mkdir -p /mavrick/digiBrush/backups

# Set ownership
sudo chown -R digi_brush_user:digi_brush_user /mavrick

# Exit VM
exit
```

### Step 2: Upload All Files
```bash
# From your local machine, upload all files
cd /Users/sahanlakshitha/mavrick/Projects/Digi_Brush/Deployment

# Upload main files
scp -i SSH-KEYS/digi_brush docker-compose.yml digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/
scp -i SSH-KEYS/digi_brush env.example digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/
scp -i SSH-KEYS/digi_brush setup.sh digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/

# Upload directories
scp -i SSH-KEYS/digi_brush -r scripts/ digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/
scp -i SSH-KEYS/digi_brush -r init-scripts/ digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/
```

### Step 3: Run Setup on VM
```bash
# Connect to VM
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168

# Navigate to deployment directory
cd /mavrick/digiBrush/deployment

# Make scripts executable
chmod +x setup.sh scripts/*.sh

# Run setup
./setup.sh
```

## 🛠️ Troubleshooting

### Common SSH Issues

#### 1. Permission Denied (publickey)
```bash
# Check key permissions
ls -la SSH-KEYS/digi_brush
# Should be: -rw-------

# Fix permissions if needed
chmod 600 SSH-KEYS/digi_brush
```

#### 2. Connection Refused
```bash
# Check if VM is running
ping 34.131.243.168

# Check if SSH service is running on VM
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168 "sudo systemctl status ssh"
```

#### 3. Host Key Verification Failed
```bash
# Remove old host key
ssh-keygen -R 34.131.243.168

# Or add to known_hosts manually
ssh-keyscan -H 34.131.243.168 >> ~/.ssh/known_hosts
```

### File Transfer Issues

#### 1. Permission Denied on Upload
```bash
# Check target directory permissions on VM
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168 "ls -la /mavrick/digiBrush/deployment/"

# Fix permissions if needed
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168 "sudo chown -R digi_brush_user:digi_brush_user /mavrick"
```

#### 2. Directory Not Found
```bash
# Create directory structure first
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168 "mkdir -p /mavrick/digiBrush/deployment"
```

## 🔐 Security Best Practices

### 1. Key Management
```bash
# Never share your private key
# Keep private key secure (600 permissions)
# Use public key for server configuration
```

### 2. Connection Security
```bash
# Use specific IP addresses when possible
# Disable root login on VM
# Use key-based authentication only
```

### 3. File Transfer Security
```bash
# Always verify file integrity after transfer
# Use checksums for important files
# Encrypt sensitive data before transfer
```

## 📊 Monitoring and Maintenance

### Check Service Status
```bash
# Connect to VM
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168

# Check Docker services
cd /mavrick/digiBrush/deployment
docker-compose ps

# Check logs
docker-compose logs -f keycloak
```

### Backup and Restore
```bash
# Run backup script
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168 "cd /mavrick/digiBrush/deployment && ./scripts/backup.sh"

# Download backup
scp -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168:/mavrick/digiBrush/backups/latest_backup.sql ./
```

## 🌐 Access URLs

After successful deployment:

- **Keycloak Admin**: `http://34.131.243.168:8080`
- **pgAdmin**: `http://34.131.243.168:5050`
- **Local Access** (with port forwarding): `http://localhost:8080`

## 📝 Quick Reference

### Essential Commands
```bash
# Connect to VM
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168

# Upload file
scp -i SSH-KEYS/digi_brush file.txt digi_brush_user@34.131.243.168:/path/

# Download file
scp -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168:/path/file.txt ./

# Port forwarding
ssh -i SSH-KEYS/digi_brush -L 8080:localhost:8080 digi_brush_user@34.131.243.168
```

This guide provides everything you need to connect to your VM and manage your Keycloak deployment! 🚀
