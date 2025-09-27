#!/bin/bash

# SSL Certificate Setup Script for Keycloak
# This script sets up SSL certificates using Let's Encrypt for production use

set -e

# Configuration
DOMAIN=""
EMAIL=""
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
    echo "  -d, --domain DOMAIN    Domain name for SSL certificate"
    echo "  -e, --email EMAIL      Email address for Let's Encrypt"
    echo "  -h, --help             Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 --domain keycloak.yourdomain.com --email admin@yourdomain.com"
}

# Function to install certbot
install_certbot() {
    print_status "Installing certbot..."
    
    if command -v certbot &> /dev/null; then
        print_success "certbot is already installed"
        return 0
    fi
    
    sudo apt-get update -y
    sudo apt-get install -y certbot
    
    print_success "certbot installed successfully"
}

# Function to obtain SSL certificate
obtain_certificate() {
    local domain=$1
    local email=$2
    
    print_status "Obtaining SSL certificate for domain: $domain"
    
    # Stop services temporarily
    print_status "Stopping services for certificate generation..."
    cd $PROJECT_DIR
    docker-compose down
    
    # Obtain certificate
    print_status "Requesting certificate from Let's Encrypt..."
    sudo certbot certonly \
        --standalone \
        --non-interactive \
        --agree-tos \
        --email $email \
        -d $domain
    
    if [ $? -eq 0 ]; then
        print_success "SSL certificate obtained successfully"
    else
        print_error "Failed to obtain SSL certificate"
        exit 1
    fi
}

# Function to update docker-compose for SSL
update_docker_compose() {
    local domain=$1
    
    print_status "Updating docker-compose.yml for SSL configuration..."
    
    # Create backup
    cp docker-compose.yml docker-compose.yml.backup
    
    # Update docker-compose.yml
    cat > docker-compose-ssl.yml << EOF
version: '3.8'

services:
  postgres:
    image: postgres:15-alpine
    container_name: keycloak-postgres
    environment:
      POSTGRES_DB: keycloak
      POSTGRES_USER: keycloak
      POSTGRES_PASSWORD: \${POSTGRES_PASSWORD}
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./init-scripts:/docker-entrypoint-initdb.d
    ports:
      - "5432:5432"
    networks:
      - keycloak-network
    restart: unless-stopped
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U keycloak -d keycloak"]
      interval: 30s
      timeout: 10s
      retries: 5

  keycloak:
    image: quay.io/keycloak/keycloak:23.0.7
    container_name: keycloak-server
    environment:
      KC_DB: postgres
      KC_DB_URL: jdbc:postgresql://postgres:5432/keycloak
      KC_DB_USERNAME: keycloak
      KC_DB_PASSWORD: \${POSTGRES_PASSWORD}
      KC_HOSTNAME: $domain
      KC_HOSTNAME_PORT: 443
      KC_HOSTNAME_STRICT_HTTPS: true
      KC_HOSTNAME_STRICT_BACKCHANNEL: false
      KC_HTTP_ENABLED: false
      KC_HOSTNAME_STRICT: true
      KC_HOSTNAME_DEBUG: false
      KEYCLOAK_ADMIN: \${KEYCLOAK_ADMIN_USER}
      KEYCLOAK_ADMIN_PASSWORD: \${KEYCLOAK_ADMIN_PASSWORD}
      KC_LOG_LEVEL: INFO
      KC_HEALTH_ENABLED: true
      KC_METRICS_ENABLED: true
    ports:
      - "80:8080"   # Redirect HTTP to HTTPS
      - "443:8443"  # HTTPS
    volumes:
      - /etc/letsencrypt/live/$domain/fullchain.pem:/etc/x509/tls/tls.crt
      - /etc/letsencrypt/live/$domain/privkey.pem:/etc/x509/tls/tls.key
    depends_on:
      postgres:
        condition: service_healthy
    networks:
      - keycloak-network
    restart: unless-stopped
    command: start
    healthcheck:
      test: ["CMD-SHELL", "curl -f https://localhost:8443/health/ready || exit 1"]
      interval: 30s
      timeout: 10s
      retries: 5
      start_period: 60s

  # HTTP to HTTPS redirect
  nginx:
    image: nginx:alpine
    container_name: keycloak-nginx
    ports:
      - "80:80"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf:ro
    depends_on:
      - keycloak
    networks:
      - keycloak-network
    restart: unless-stopped

  # Optional: pgAdmin for database management
  pgadmin:
    image: dpage/pgadmin4:latest
    container_name: keycloak-pgadmin
    environment:
      PGADMIN_DEFAULT_EMAIL: \${PGADMIN_EMAIL}
      PGADMIN_DEFAULT_PASSWORD: \${PGADMIN_PASSWORD}
      PGADMIN_CONFIG_SERVER_MODE: 'False'
    ports:
      - "5050:80"
    depends_on:
      - postgres
    networks:
      - keycloak-network
    restart: unless-stopped
    volumes:
      - pgadmin_data:/var/lib/pgadmin

volumes:
  postgres_data:
    driver: local
  pgadmin_data:
    driver: local

networks:
  keycloak-network:
    driver: bridge
EOF

    print_success "SSL-enabled docker-compose.yml created"
}

# Function to create nginx configuration
create_nginx_config() {
    local domain=$1
    
    print_status "Creating nginx configuration for HTTP to HTTPS redirect..."
    
    cat > nginx.conf << EOF
events {
    worker_connections 1024;
}

http {
    server {
        listen 80;
        server_name $domain;
        
        # Redirect all HTTP traffic to HTTPS
        return 301 https://\$server_name\$request_uri;
    }
}
EOF

    print_success "nginx configuration created"
}

# Function to update environment file
update_env_file() {
    local domain=$1
    
    print_status "Updating environment file with domain configuration..."
    
    if [ -f ".env" ]; then
        # Update KEYCLOAK_HOSTNAME
        sed -i "s/KEYCLOAK_HOSTNAME=.*/KEYCLOAK_HOSTNAME=$domain/" .env
        print_success "Environment file updated"
    else
        print_warning "No .env file found. Please create one manually."
    fi
}

# Function to setup certificate renewal
setup_renewal() {
    print_status "Setting up automatic certificate renewal..."
    
    # Create renewal script
    cat > /home/$USER/renew-ssl.sh << 'EOF'
#!/bin/bash
# SSL Certificate Renewal Script

PROJECT_DIR="/mavrick/digiBrush/deployment"
DOMAIN="your-domain-here"

# Renew certificate
sudo certbot renew --quiet

# Restart services if certificate was renewed
if [ $? -eq 0 ]; then
    cd $PROJECT_DIR
    docker-compose -f docker-compose-ssl.yml restart keycloak
    echo "$(date): SSL certificate renewed and services restarted" >> /var/log/ssl-renewal.log
fi
EOF

    # Make script executable
    chmod +x /home/$USER/renew-ssl.sh
    
    # Add to crontab for automatic renewal (twice daily)
    (crontab -l 2>/dev/null; echo "0 2,14 * * * /home/$USER/renew-ssl.sh") | crontab -
    
    print_success "Automatic certificate renewal configured"
}

# Function to start services with SSL
start_ssl_services() {
    print_status "Starting services with SSL configuration..."
    
    cd $PROJECT_DIR
    docker-compose -f docker-compose-ssl.yml up -d
    
    print_success "Services started with SSL configuration"
}

# Main function
main() {
    print_status "Starting SSL setup for Keycloak..."
    
    # Validate inputs
    if [ -z "$DOMAIN" ] || [ -z "$EMAIL" ]; then
        print_error "Domain and email are required"
        show_usage
        exit 1
    fi
    
    # Check if running as root
    if [[ $EUID -eq 0 ]]; then
        print_error "This script should not be run as root"
        exit 1
    fi
    
    # Install certbot
    install_certbot
    
    # Obtain SSL certificate
    obtain_certificate $DOMAIN $EMAIL
    
    # Update configurations
    update_docker_compose $DOMAIN
    create_nginx_config $DOMAIN
    update_env_file $DOMAIN
    
    # Setup renewal
    setup_renewal
    
    # Start services
    start_ssl_services
    
    print_success "🎉 SSL setup completed successfully!"
    echo ""
    echo "Access URLs:"
    echo "  Keycloak Admin: https://$DOMAIN"
    echo "  pgAdmin: https://$DOMAIN:5050"
    echo ""
    echo "Note: HTTP traffic will be automatically redirected to HTTPS"
    echo "Certificate will be automatically renewed twice daily"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -d|--domain)
            DOMAIN="$2"
            shift 2
            ;;
        -e|--email)
            EMAIL="$2"
            shift 2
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

# Run main function
main
