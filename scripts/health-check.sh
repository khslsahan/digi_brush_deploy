#!/bin/bash

# Keycloak + PostgreSQL Health Check Script
# This script checks the health of all services and provides status information

set -e

# Configuration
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

# Function to check if service is running
check_service() {
    local service_name=$1
    local container_name=$2
    
    if docker ps --format "table {{.Names}}" | grep -q "^$container_name$"; then
        print_success "$service_name is running"
        return 0
    else
        print_error "$service_name is not running"
        return 1
    fi
}

# Function to check service health
check_health() {
    local service_name=$1
    local container_name=$2
    local health_endpoint=$3
    
    if [ -n "$health_endpoint" ]; then
        if docker exec $container_name curl -f $health_endpoint >/dev/null 2>&1; then
            print_success "$service_name health check passed"
            return 0
        else
            print_error "$service_name health check failed"
            return 1
        fi
    else
        print_warning "$service_name health check not configured"
        return 0
    fi
}

# Function to check database connectivity
check_database() {
    local container_name="keycloak-postgres"
    
    if docker exec $container_name pg_isready -U keycloak -d keycloak >/dev/null 2>&1; then
        print_success "PostgreSQL database is accessible"
        return 0
    else
        print_error "PostgreSQL database is not accessible"
        return 1
    fi
}

# Function to check Keycloak admin access
check_keycloak_admin() {
    local container_name="keycloak-server"
    local admin_url="http://localhost:8080/admin"
    
    if docker exec $container_name curl -f $admin_url >/dev/null 2>&1; then
        print_success "Keycloak admin console is accessible"
        return 0
    else
        print_error "Keycloak admin console is not accessible"
        return 1
    fi
}

# Function to get service logs
get_service_logs() {
    local service_name=$1
    local lines=${2:-10}
    
    print_status "Last $lines lines of $service_name logs:"
    echo "----------------------------------------"
    docker-compose logs --tail=$lines $service_name
    echo "----------------------------------------"
}

# Function to show system resources
show_system_resources() {
    print_status "System Resources:"
    echo "==================="
    echo "Memory Usage:"
    free -h
    echo ""
    echo "Disk Usage:"
    df -h
    echo ""
    echo "Docker Resource Usage:"
    docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}\t{{.BlockIO}}"
}

# Function to show network connectivity
show_network_info() {
    print_status "Network Information:"
    echo "======================"
    echo "External IP: $(curl -s ifconfig.me 2>/dev/null || echo 'Unable to determine')"
    echo "Internal IP: $(hostname -I | awk '{print $1}')"
    echo ""
    echo "Open Ports:"
    netstat -tulpn | grep -E ':(8080|8443|5432|5050)' | while read line; do
        echo "  $line"
    done
}

# Main health check function
main() {
    print_status "Starting health check for Keycloak + PostgreSQL deployment..."
    echo ""
    
    # Change to project directory
    cd $PROJECT_DIR
    
    # Check if docker-compose is available
    if ! command -v docker-compose &> /dev/null; then
        print_error "docker-compose is not installed or not in PATH"
        exit 1
    fi
    
    # Check if services are defined
    if [ ! -f "docker-compose.yml" ]; then
        print_error "docker-compose.yml not found in current directory"
        exit 1
    fi
    
    # Overall status
    echo "=== SERVICE STATUS ==="
    check_service "PostgreSQL" "keycloak-postgres"
    check_service "Keycloak" "keycloak-server"
    check_service "pgAdmin" "keycloak-pgadmin"
    echo ""
    
    # Health checks
    echo "=== HEALTH CHECKS ==="
    check_database
    check_health "Keycloak" "keycloak-server" "http://localhost:8080/health/ready"
    check_keycloak_admin
    echo ""
    
    # Service details
    echo "=== SERVICE DETAILS ==="
    docker-compose ps
    echo ""
    
    # System resources
    show_system_resources
    echo ""
    
    # Network information
    show_network_info
    echo ""
    
    # Recent logs
    echo "=== RECENT LOGS ==="
    get_service_logs "keycloak" 5
    get_service_logs "postgres" 5
    echo ""
    
    # Summary
    echo "=== SUMMARY ==="
    if docker ps --format "table {{.Names}}" | grep -q "keycloak-postgres" && \
       docker ps --format "table {{.Names}}" | grep -q "keycloak-server"; then
        print_success "All critical services are running"
        echo ""
        echo "Access URLs:"
        echo "  Keycloak Admin: http://$(curl -s ifconfig.me 2>/dev/null || echo 'your-vm-ip'):8080"
        echo "  pgAdmin: http://$(curl -s ifconfig.me 2>/dev/null || echo 'your-vm-ip'):5050"
    else
        print_error "Some services are not running properly"
        echo ""
        echo "Troubleshooting steps:"
        echo "1. Check logs: docker-compose logs -f"
        echo "2. Restart services: docker-compose restart"
        echo "3. Check system resources: free -h && df -h"
        echo "4. Check firewall rules"
    fi
}

# Parse command line arguments
case "${1:-}" in
    --logs)
        get_service_logs "${2:-keycloak}" "${3:-20}"
        ;;
    --resources)
        show_system_resources
        ;;
    --network)
        show_network_info
        ;;
    --help)
        echo "Usage: $0 [OPTIONS]"
        echo ""
        echo "Options:"
        echo "  --logs [service] [lines]    Show logs for specific service"
        echo "  --resources                 Show system resource usage"
        echo "  --network                   Show network information"
        echo "  --help                      Show this help message"
        echo ""
        echo "Examples:"
        echo "  $0                          # Full health check"
        echo "  $0 --logs keycloak 20       # Show last 20 lines of Keycloak logs"
        echo "  $0 --resources              # Show system resources"
        ;;
    *)
        main
        ;;
esac
