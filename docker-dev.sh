#!/bin/bash
# Quick Docker development setup script for Rosescake

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Helper functions
print_step() {
    echo -e "${GREEN}→${NC} $1"
}

print_info() {
    echo -e "${YELLOW}ℹ${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed. Please install Docker first."
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    print_error "Docker Compose is not installed. Please install Docker Compose first."
    exit 1
fi

# Main menu
show_menu() {
    echo ""
    echo "Rosescake Docker Development Setup"
    echo "==================================="
    echo "1) Start development environment (with database setup)"
    echo "2) Start without setup"
    echo "3) Stop containers"
    echo "4) Reset database"
    echo "5) View logs"
    echo "6) Open Rails console"
    echo "7) Run tests"
    echo "8) Exit"
    echo ""
}

# Start with full setup
start_full() {
    print_step "Building Docker image..."
    docker-compose build app

    print_step "Starting containers..."
    docker-compose up -d

    print_info "Waiting for PostgreSQL to be ready..."
    sleep 3

    print_step "Preparing database..."
    docker-compose exec -T app bin/rails db:prepare

    print_step "Seeding database..."
    docker-compose exec -T app bin/rails db:seed

    print_success "Everything is ready!"
    echo ""
    echo "Access your app at: http://localhost:3000"
    echo ""
    echo "Useful commands:"
    echo "  make docker-logs      - View app logs"
    echo "  make docker-shell     - Open bash in container"
    echo "  make docker-console   - Rails console"
    echo "  make docker-down      - Stop containers"
}

# Start without setup
start_simple() {
    print_step "Starting containers..."
    docker-compose up -d

    print_success "Containers started!"
    echo ""
    echo "Access your app at: http://localhost:3000"
    echo ""
    echo "Don't forget to run: make docker-db-prepare"
}

# Stop containers
stop_containers() {
    print_step "Stopping containers..."
    docker-compose down
    print_success "Containers stopped!"
}

# Reset database
reset_db() {
    print_step "Resetting database..."
    docker-compose exec -T app bin/rails db:reset
    print_success "Database reset!"
}

# View logs
view_logs() {
    docker-compose logs -f app
}

# Open console
open_console() {
    docker-compose exec app bin/rails console
}

# Run tests
run_tests() {
    docker-compose exec app bin/rails test
}

# Main loop
while true; do
    show_menu
    read -p "Choose an option (1-8): " choice

    case $choice in
        1) start_full ;;
        2) start_simple ;;
        3) stop_containers ;;
        4) reset_db ;;
        5) view_logs ;;
        6) open_console ;;
        7) run_tests ;;
        8) print_info "Goodbye!"; exit 0 ;;
        *) print_error "Invalid option. Please try again." ;;
    esac
done
