# Quick Reference - Digi Brush Keycloak Deployment

## 🔑 Your VM Details
- **VM IP**: `34.131.243.168`
- **Username**: `digi_brush_user`
- **SSH Key**: `SSH-KEYS/digi_brush`
- **Deployment Path**: `/mavrick/digiBrush/deployment`

## 🚀 Quick Commands

### Connect to VM
```bash
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168
```

### Deploy Everything (Automated)
```bash
./deploy-to-vm.sh
```

### Deploy Step by Step
```bash
# 1. Create directories and upload files
./deploy-to-vm.sh --setup-only

# 2. Run setup on VM
./deploy-to-vm.sh --run-setup
```

### Check Status
```bash
./deploy-to-vm.sh --check-status
```

### View Logs
```bash
./deploy-to-vm.sh --view-logs
```

### Run Backup
```bash
./deploy-to-vm.sh --backup
```

## 📁 File Upload Commands

### Upload Single File
```bash
scp -i SSH-KEYS/digi_brush docker-compose.yml digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/
```

### Upload Directory
```bash
scp -i SSH-KEYS/digi_brush -r scripts/ digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/
```

### Upload Everything
```bash
scp -i SSH-KEYS/digi_brush -r . digi_brush_user@34.131.243.168:/mavrick/digiBrush/deployment/
```

## 🌐 Access URLs

- **Keycloak Admin**: http://34.131.243.168:8080
- **pgAdmin**: http://34.131.243.168:5050
- **Local Access** (port forwarding): http://localhost:8080

## ⚠️ HTTP Access Configuration

**Important**: Keycloak 26.0.7 requires configuration to allow HTTP access for development.

### Quick Fix (Database Level)
```bash
# Connect to VM and run:
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168
cd /mavrick/digiBrush/deployment
docker exec -it keycloak-postgres psql -U keycloak -d keycloak -c "UPDATE realm SET ssl_required = 'NONE' WHERE name = 'master';"
docker-compose restart keycloak
```

### Complete Reset (If you can lose data)
```bash
# Connect to VM and run:
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168
cd /mavrick/digiBrush/deployment
docker-compose down -v
sudo rm -rf /mavrick/digiBrush/volumes/postgres/data/*
sudo rm -rf /mavrick/digiBrush/volumes/pgadmin/data/*
docker-compose up -d
```

## 🔧 Port Forwarding (for local development)

```bash
# Forward Keycloak port
ssh -i SSH-KEYS/digi_brush -L 8080:localhost:8080 digi_brush_user@34.131.243.168

# Forward pgAdmin port
ssh -i SSH-KEYS/digi_brush -L 5050:localhost:5050 digi_brush_user@34.131.243.168

# Forward both ports
ssh -i SSH-KEYS/digi_brush -L 8080:localhost:8080 -L 5050:localhost:5050 digi_brush_user@34.131.243.168
```

## 🛠️ Troubleshooting

### Fix SSH Key Permissions
```bash
chmod 600 SSH-KEYS/digi_brush
```

### Check VM Status
```bash
ping 34.131.243.168
```

### Check Services on VM
```bash
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168 "cd /mavrick/digiBrush/deployment && docker-compose ps"
```

### View Service Logs
```bash
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168 "cd /mavrick/digiBrush/deployment && docker-compose logs -f keycloak"
```

### Fix "HTTPS Required" Error
```bash
# Quick database fix:
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168 "cd /mavrick/digiBrush/deployment && docker exec -it keycloak-postgres psql -U keycloak -d keycloak -c \"UPDATE realm SET ssl_required = 'NONE' WHERE name = 'master';\" && docker-compose restart keycloak"
```

## 📋 Environment Configuration

After deployment, edit the environment file on the VM:
```bash
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168
cd /mavrick/digiBrush/deployment
nano .env
```

Update these values:
- `POSTGRES_PASSWORD`: Your secure password
- `KEYCLOAK_ADMIN_PASSWORD`: Your admin password
- `KEYCLOAK_HOSTNAME`: 34.131.243.168

## 🔄 Restart Services

```bash
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168 "cd /mavrick/digiBrush/deployment && docker-compose restart"
```

## 📊 Monitor Resources

```bash
ssh -i SSH-KEYS/digi_brush digi_brush_user@34.131.243.168 "free -h && df -h"
```

## 🎯 First Time Setup

1. **Set key permissions**: `chmod 600 SSH-KEYS/digi_brush`
2. **Deploy everything**: `./deploy-to-vm.sh`
3. **Access Keycloak**: http://34.131.243.168:8080
4. **Login**: Use admin credentials from .env file
5. **Create realm**: Set up your application realm

## 📞 Support

If you encounter issues:
1. Check the logs: `./deploy-to-vm.sh --view-logs`
2. Check status: `./deploy-to-vm.sh --check-status`
3. Review the full SSH guide: `SSH_CONNECTION_GUIDE.md`
4. Check the installation guide: `INSTALLATION_GUIDE.md`
