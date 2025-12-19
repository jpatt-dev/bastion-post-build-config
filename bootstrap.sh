#!/bin/bash

# Bootstrap script for Bastion Post-Build Configuration
# This script prepares a RHEL 9 system to run the bastion configuration locally
# without requiring Ansible Automation Platform (AAP)

set -euo pipefail

# Script configuration
SCRIPT_NAME="Bastion Bootstrap"
LOG_FILE="bootstrap.log"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging function
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

# Print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1" | tee -a "$LOG_FILE"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1" | tee -a "$LOG_FILE"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1" | tee -a "$LOG_FILE"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"
}

# Check if running as root or with sudo
check_privileges() {
    if [[ $EUID -ne 0 ]]; then
        print_error "This script must be run as root or with sudo"
        exit 1
    fi
}

# Check RHEL version
check_rhel_version() {
    print_status "Checking RHEL version..."
    
    if [[ ! -f /etc/redhat-release ]]; then
        print_error "This script is designed for RHEL systems only"
        exit 1
    fi
    
    RHEL_VERSION=$(grep -oE '[0-9]+' /etc/redhat-release | head -1)
    
    if [[ "$RHEL_VERSION" != "9" ]]; then
        print_error "This script requires RHEL 9.x (detected: RHEL $RHEL_VERSION)"
        exit 1
    fi
    
    print_success "RHEL 9 detected"
}

# Install required packages
install_packages() {
    print_status "Installing required packages..."
    
    # Update system first
    print_status "Updating system packages..."
    dnf update -y 2>&1 | tee -a "$LOG_FILE"
    
    # Install ansible-core and dependencies
    print_status "Installing ansible-core and dependencies..."
    dnf install -y ansible-core python3-pip git 2>&1 | tee -a "$LOG_FILE"
    
    print_success "Required packages installed"
}

# Install Ansible collections
install_collections() {
    print_status "Installing required Ansible collections..."
    
    if [[ -f "$REPO_DIR/requirements.yml" ]]; then
        ansible-galaxy collection install -r "$REPO_DIR/requirements.yml" 2>&1 | tee -a "$LOG_FILE"
        print_success "Ansible collections installed"
    else
        print_warning "requirements.yml not found, skipping collection installation"
    fi
}



# Main execution
main() {
    echo -e "${GREEN}${SCRIPT_NAME} - Starting...${NC}"
    echo ""
    
    cd "$REPO_DIR"
    
    log "Starting bootstrap process"
    
    check_privileges
    check_rhel_version
    install_packages
    install_collections
    
    print_success "Bootstrap process completed successfully"
    log "Bootstrap process completed successfully"
}

# Error handling
trap 'print_error "An error occurred. Check $LOG_FILE for details."; exit 1' ERR

# Run main function
main "$@"