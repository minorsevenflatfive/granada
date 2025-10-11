#!/bin/bash

set -e

COMPOSE_FILE="compose.yaml"
PROJECT_NAME="granada"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}  Granada Docker Management${NC}"
    echo -e "${BLUE}========================================${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

check_docker() {
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed. Please install Docker first."
        exit 1
    fi

    if ! docker info &> /dev/null; then
        print_error "Docker daemon is not running. Please start Docker."
        exit 1
    fi
}

start_services() {
    print_header
    print_info "Starting Granada services..."
    docker compose -f "$COMPOSE_FILE" -p "$PROJECT_NAME" up -d
    print_success "Services started successfully!"
    show_status
}

stop_services() {
    print_header
    print_info "Stopping Granada services..."
    docker compose -f "$COMPOSE_FILE" -p "$PROJECT_NAME" down
    print_success "Services stopped successfully!"
}

restart_services() {
    print_header
    print_info "Restarting Granada services..."
    docker compose -f "$COMPOSE_FILE" -p "$PROJECT_NAME" restart
    print_success "Services restarted successfully!"
    show_status
}

show_status() {
    echo ""
    print_info "Service Status:"
    docker compose -f "$COMPOSE_FILE" -p "$PROJECT_NAME" ps
    echo ""
    print_info "Access Points:"
    echo "  • PostgreSQL: localhost:5432"
    echo "    - Database: granada_db"
    echo "    - User: granada_user"
    echo "    - Password: granada_pass"
    echo ""
    echo "  • Redis: localhost:6379"
    echo "    - Password: granada_redis_pass"
    echo ""
    echo "  • RabbitMQ:"
    echo "    - AMQP: localhost:5672"
    echo "    - Management UI: http://localhost:15672"
    echo "    - User: granada_user"
    echo "    - Password: granada_pass"
    echo ""
    echo "  • Adminer (DB UI): http://localhost:8081"
    echo "    - Server: postgres"
    echo "    - User: granada_user"
    echo "    - Password: granada_pass"
    echo ""
}

show_logs() {
    print_header
    local service=$1
    if [ -z "$service" ]; then
        print_info "Showing logs for all services (Ctrl+C to exit)..."
        docker compose -f "$COMPOSE_FILE" -p "$PROJECT_NAME" logs -f
    else
        print_info "Showing logs for $service (Ctrl+C to exit)..."
        docker compose -f "$COMPOSE_FILE" -p "$PROJECT_NAME" logs -f "$service"
    fi
}

clean_all() {
    print_header
    print_error "WARNING: This will remove all containers, volumes, and data!"
    read -p "Are you sure you want to continue? (yes/no): " confirm
    if [ "$confirm" = "yes" ]; then
        print_info "Cleaning up all Granada services and data..."
        docker compose -f "$COMPOSE_FILE" -p "$PROJECT_NAME" down -v
        print_success "Cleanup completed!"
    else
        print_info "Cleanup cancelled."
    fi
}

reset_db() {
    print_header
    print_error "WARNING: This will delete all database data!"
    read -p "Are you sure you want to reset the database? (yes/no): " confirm
    if [ "$confirm" = "yes" ]; then
        print_info "Resetting PostgreSQL database..."
        docker compose -f "$COMPOSE_FILE" -p "$PROJECT_NAME" stop postgres
        docker compose -f "$COMPOSE_FILE" -p "$PROJECT_NAME" rm -f postgres
        docker volume rm "${PROJECT_NAME}_postgres_data" 2>/dev/null || true
        docker compose -f "$COMPOSE_FILE" -p "$PROJECT_NAME" up -d postgres
        print_success "Database reset completed!"
    else
        print_info "Database reset cancelled."
    fi
}

shell_service() {
    local service=$1
    if [ -z "$service" ]; then
        print_error "Please specify a service name (postgres, redis, rabbitmq)"
        exit 1
    fi

    print_info "Opening shell in $service container..."
    case "$service" in
        postgres)
            docker exec -it granada-postgres psql -U granada_user -d granada_db
            ;;
        redis)
            docker exec -it granada-redis redis-cli -a granada_redis_pass
            ;;
        rabbitmq)
            docker exec -it granada-rabbitmq /bin/sh
            ;;
        *)
            print_error "Unknown service: $service"
            exit 1
            ;;
    esac
}

show_help() {
    print_header
    echo "Usage: $0 [command] [options]"
    echo ""
    echo "Commands:"
    echo "  start       - Start all services"
    echo "  stop        - Stop all services"
    echo "  restart     - Restart all services"
    echo "  status      - Show service status and access points"
    echo "  logs [svc]  - Show logs (optionally for specific service)"
    echo "  clean       - Remove all containers and volumes (destructive!)"
    echo "  reset-db    - Reset PostgreSQL database (destructive!)"
    echo "  shell <svc> - Open shell in service (postgres|redis|rabbitmq)"
    echo "  help        - Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 start              # Start all services"
    echo "  $0 logs postgres      # Show PostgreSQL logs"
    echo "  $0 shell postgres     # Connect to PostgreSQL CLI"
    echo "  $0 shell redis        # Connect to Redis CLI"
    echo ""
}

# Main script logic
check_docker

case "${1:-help}" in
    start)
        start_services
        ;;
    stop)
        stop_services
        ;;
    restart)
        restart_services
        ;;
    status)
        print_header
        show_status
        ;;
    logs)
        show_logs "$2"
        ;;
    clean)
        clean_all
        ;;
    reset-db)
        reset_db
        ;;
    shell)
        shell_service "$2"
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        print_error "Unknown command: $1"
        echo ""
        show_help
        exit 1
        ;;
esac
