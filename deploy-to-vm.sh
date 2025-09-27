#!/bin/bash

# Deploy Keycloak + PostgreSQL to Google Cloud VM
# This script automates the deployment process using your specific SSH configuration

set -e

# Configuration
VM_IP="34.131.243.168"
VM_USER="digi_brush_user"
SSH_KEY="SSH-KEYS/digi_brush"
VM_DEPLOYMENT_PATH="/mavrick/digiBrush/deployment"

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
    echo "  --setup-only       Only create directories and upload files (skip setup)"
    echo "  --upload-only      Only upload files (skip directory creation and setup)"
    echo "  --run-setup        Only run setup script on VM"
    echo "  --check-status     Check service status on VM"
    echo "  --view-logs        View Keycloak logs"
    echo "  --backup           Run backup on VM"
    echo "  --help             Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                 # Full deployment"
    echo "  $0 --setup-only    # Just upload files"
    echo "  $0 --check-status  # Check if services are running"
}

# Function to check prerequisites
check_prerequisites() {
    print_status "Checking prerequisites..."
    
    # Check if SSH key exists
    if [ ! -f "$SSH_KEY" ]; then
        print_error "SSH key not found: $SSH_KEY"
        exit 1
    fi
    
    # Check if SSH key has correct permissions
    if [ "$(stat -c %a "$SSH_KEY" 2>/dev/null || stat -f %A "$SSH_KEY" 2>/dev/null)" != "600" ]; then
        print_warning "Setting correct permissions for SSH key..."
        chmod 600 "$SSH_KEY"
    fi
    
    # Check if required files exist
    local required_files=("docker-compose.yml" "env.example" "setup.sh")
    for file in "${required_files[@]}"; do
        if [ ! -f "$file" ]; then
            print_error "Required file not found: $file"
            exit 1
        fi
    done
    
    print_success "Prerequisites check passed"
}

# Function to test SSH connection
test_ssh_connection() {
    print_status "Testing SSH connection to VM..."
    
    if ssh -i "$SSH_KEY" -o ConnectTimeout=10 -o BatchMode=yes "$VM_USER@$VM_IP" "echo 'SSH connection successful'" >/dev/null 2>&1; then
        print_success "SSH connection successful"
    else
        print_error "SSH connection failed. Please check:"
        echo "  - VM is running"
        echo "  - SSH key permissions (should be 600)"
        echo "  - VM IP address: $VM_IP"
        echo "  - Username: $VM_USER"
        exit 1
    fi
}

# Function to create directories on VM
create_directories() {
    print_status "Creating directory structure on VM..."
    
    ssh -i "$SSH_KEY" "$VM_USER@$VM_IP" << 'EOF'
        # Create directory structure
        sudo mkdir -p /mavrick/digiBrush/deployment
        sudo mkdir -p /mavrick/digiBrush/volumes/postgres/data
        sudo mkdir -p /mavrick/digiBrush/volumes/pgadmin/data
        sudo mkdir -p /mavrick/digiBrush/backups
        
        # Set ownership
        sudo chown -R digi_brush_user:digi_brush_user /mavrick
        
        # Verify structure
        echo "Directory structure created:"
        ls -la /mavrick/digiBrush/
EOF
    
    print_success "Directory structure created on VM"
}

# Function to upload files to VM
upload_files() {
    print_status "Uploading files to VM..."
    
    # Upload main files
    print_status "Uploading main configuration files..."
    scp -i "$SSH_KEY" docker-compose.yml "$VM_USER@$VM_IP:$VM_DEPLOYMENT_PATH/"
    scp -i "$SSH_KEY" env.example "$VM_USER@$VM_IP:$VM_DEPLOYMENT_PATH/"
    scp -i "$SSH_KEY" setup.sh "$VM_USER@$VM_IP:$VM_DEPLOYMENT_PATH/"
    
    # Upload directories
    print_status "Uploading scripts directory..."
    scp -i "$SSH_KEY" -r scripts/ "$VM_USER@$VM_IP:$VM_DEPLOYMENT_PATH/"
    
    print_status "Uploading init-scripts directory..."
    scp -i "$SSH_KEY" -r init-scripts/ "$VM_USER@$VM_IP:$VM_DEPLOYMENT_PATH/"
    
    print_success "Files uploaded successfully"
}

# Function to run setup on VM
run_setup() {
    print_status "Running setup on VM..."
    
    ssh -i "$SSH_KEY" "$VM_USER@$VM_IP" << 'EOF'
        cd /mavrick/digiBrush/deployment
        
        # Make scripts executable
        chmod +x setup.sh scripts/*.sh
        
        # Run setup
        ./setup.sh
EOF
    
    print_success "Setup completed on VM"
}

# Function to check service status
check_status() {
    print_status "Checking service status on VM..."
    
    ssh -i "$SSH_KEY" "$VM_USER@$VM_IP" << 'EOF'
        cd /mavrick/digiBrush/deployment
        
        echo "=== Docker Services Status ==="
        docker-compose ps
        
        echo ""
        echo "=== System Resources ==="
        free -h
        df -h
        
        echo ""
        echo "=== Network Status ==="
        netstat -tulpn | grep -E ':(8080|8443|5432|5050)'
EOF
}

# Function to view logs
view_logs() {
    print_status "Viewing Keycloak logs..."
    
    ssh -i "$SSH_KEY" "$VM_USER@$VM_IP" << 'EOF'
        cd /mavrick/digiBrush/deployment
        docker-compose logs -f keycloak
EOF
}

# Function to run backup
run_backup() {
    print_status "Running backup on VM..."
    
    ssh -i "$SSH_KEY" "$VM_USER@$VM_IP" << 'EOF'
        cd /mavrick/digiBrush/deployment
        ./scripts/backup.sh
EOF
    
    print_success "Backup completed"
}

# Function to show access information
show_access_info() {
    print_success "🎉 Deployment completed successfully!"
    echo ""
    echo "📋 Access Information:"
    echo "====================="
    echo "Keycloak Admin Console: http://$VM_IP:8080"
    echo "pgAdmin: http://$VM_IP:5050"
    echo "PostgreSQL: $VM_IP:5432 (internal only)"
    echo ""
    echo "🔧 Management Commands:"
    echo "======================"
    echo "Check status: $0 --check-status"
    echo "View logs: $0 --view-logs"
    echo "Run backup: $0 --backup"
    echo "SSH to VM: ssh -i $SSH_KEY $VM_USER@$VM_IP"
    echo ""
    echo "📝 Next Steps:"
    echo "============="
    echo "1. Access Keycloak admin console and create your realm"
    echo "2. Configure your applications to use Keycloak"
    echo "3. Set up SSL certificates for production use"
    echo "4. Configure firewall rules for your VM"
}

# Main function
main() {
    local setup_only=false
    local upload_only=false
    local run_setup_only=false
    local check_status_only=false
    local view_logs_only=false
    local backup_only=false
    
    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --setup-only)
                setup_only=true
                shift
                ;;
            --upload-only)
                upload_only=true
                shift
                ;;
            --run-setup)
                run_setup_only=true
                shift
                ;;
            --check-status)
                check_status_only=true
                shift
                ;;
            --view-logs)
                view_logs_only=true
                shift
                ;;
            --backup)
                backup_only=true
                shift
                ;;
            --help)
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
    
    # Execute based on options
    if [ "$backup_only" = true ]; then
        check_prerequisites
        test_ssh_connection
        run_backup
    elif [ "$view_logs_only" = true ]; then
        check_prerequisites
        test_ssh_connection
        view_logs
    elif [ "$check_status_only" = true ]; then
        check_prerequisites
        test_ssh_connection
        check_status
    elif [ "$run_setup_only" = true ]; then
        check_prerequisites
        test_ssh_connection
        run_setup
        show_access_info
    elif [ "$upload_only" = true ]; then
        check_prerequisites
        test_ssh_connection
        upload_files
        print_success "Files uploaded. Run '$0 --run-setup' to complete setup."
    elif [ "$setup_only" = true ]; then
        check_prerequisites
        test_ssh_connection
        create_directories
        upload_files
        print_success "Setup completed. Run '$0 --run-setup' to start services."
    else
        # Full deployment
        check_prerequisites
        test_ssh_connection
        create_directories
        upload_files
        run_setup
        show_access_info
    fi
}

# Run main function
main "$@"
