#!/bin/bash

# Keycloak + PostgreSQL Setup Script for Google Cloud VM
# This script sets up Docker, Docker Compose, and configures the environment

set -e

echo "🚀 Starting Keycloak + PostgreSQL setup on Google Cloud VM..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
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

# Check if running as root
if [[ $EUID -eq 0 ]]; then
   print_error "This script should not be run as root for security reasons"
   exit 1
fi

# Update system packages
print_status "Updating system packages..."
sudo apt-get update -y
sudo apt-get upgrade -y

# Install required packages
print_status "Installing required packages..."
sudo apt-get install -y \
    apt-transport-https \
    ca-certificates \
    curl \
    gnupg \
    lsb-release \
    software-properties-common \
    git \
    unzip \
    wget

# Install Docker
print_status "Installing Docker..."
if ! command -v docker &> /dev/null; then
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    sudo apt-get update -y
    sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
else
    print_success "Docker is already installed"
fi

# Add current user to docker group
print_status "Adding user to docker group..."
sudo usermod -aG docker $USER

# Install Docker Compose (standalone)
print_status "Installing Docker Compose..."
if ! command -v docker-compose &> /dev/null; then
    sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
else
    print_success "Docker Compose is already installed"
fi

# Create project directory structure
print_status "Setting up project directory structure..."
sudo mkdir -p /mavrick/digiBrush/deployment
sudo chown -R $USER:$USER /mavrick
cd /mavrick/digiBrush/deployment

# Copy configuration files (assuming they're in the current directory)
if [ -f "docker-compose.yml" ]; then
    print_success "Docker Compose file found"
else
    print_error "docker-compose.yml not found in current directory"
    exit 1
fi

# Create environment file
print_status "Creating environment configuration..."
if [ ! -f ".env" ]; then
    if [ -f "env.example" ]; then
        cp env.example .env
        print_warning "Please edit .env file with your actual configuration values"
    else
        print_error "env.example file not found"
        exit 1
    fi
fi

# Get VM external IP
print_status "Detecting VM external IP..."
EXTERNAL_IP=$(curl -s ifconfig.me || curl -s ipinfo.io/ip || echo "unknown")
print_status "External IP detected: $EXTERNAL_IP"

# Update .env file with external IP
if [ -f ".env" ]; then
    sed -i "s/your-vm-external-ip/$EXTERNAL_IP/g" .env
    print_success "Updated .env file with external IP: $EXTERNAL_IP"
fi

# Create necessary directories
print_status "Creating necessary directories..."
mkdir -p init-scripts
mkdir -p /mavrick/digiBrush/volumes/postgres/data
mkdir -p /mavrick/digiBrush/volumes/pgadmin/data
mkdir -p /mavrick/digiBrush/backups

# Set proper permissions
print_status "Setting up permissions..."
sudo chown -R $USER:$USER /mavrick/digiBrush/deployment
chmod +x /mavrick/digiBrush/deployment/setup.sh

# Start services
print_status "Starting Keycloak and PostgreSQL services..."
docker-compose up -d

# Wait for services to be ready
print_status "Waiting for services to start..."
sleep 30

# Check service status
print_status "Checking service status..."
docker-compose ps

# Display access information
print_success "🎉 Setup completed successfully!"
echo ""
echo "📋 Access Information:"
echo "====================="
echo "Keycloak Admin Console: http://$EXTERNAL_IP:8080"
echo "Keycloak Admin User: admin (check .env for password)"
echo "PostgreSQL: localhost:5432"
echo "pgAdmin: http://$EXTERNAL_IP:5050 (if enabled)"
echo ""
echo "🔧 Next Steps:"
echo "1. Access Keycloak admin console and create your realm"
echo "2. Configure your applications to use Keycloak"
echo "3. Set up SSL certificates for production use"
echo "4. Configure firewall rules for your VM"
echo ""
echo "📝 Useful Commands:"
echo "docker-compose logs -f keycloak    # View Keycloak logs"
echo "docker-compose logs -f postgres    # View PostgreSQL logs"
echo "docker-compose restart keycloak    # Restart Keycloak"
echo "docker-compose down                # Stop all services"
echo "docker-compose up -d               # Start all services"

print_warning "Please log out and log back in for Docker group changes to take effect"
