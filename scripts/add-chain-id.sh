#!/bin/bash

# Safe Deployment Chain ID Adder - Bash Version
# 
# Usage:
# VERSION=1.4.1 CHAIN_ID=12345 DEPLOYMENT_TYPE=canonical ./scripts/add-chain-id.sh
# 
# Environment Variables:
# - VERSION: The Safe version (e.g., "1.4.1", "1.3.0", "1.5.0")
# - CHAIN_ID: The chain ID to add (e.g., "12345")
# - DEPLOYMENT_TYPE: The deployment type to use (default: "canonical")
#   Options: "canonical", "eip155", "zksync", or custom deployment name

set -uo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
ASSETS_DIR="$PROJECT_ROOT/src/assets"

# Print colored output
print_error() {
    echo -e "${RED}❌ $1${NC}" >&2
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_info() {
    echo -e "${BLUE}📋 $1${NC}"
}

print_file() {
    echo -e "${BLUE}📄 $1${NC}"
}

# Validate environment variables
validate_environment() {
    if [[ -z "${VERSION:-}" ]]; then
        print_error "VERSION environment variable is required"
        echo "   Example: VERSION=1.4.1"
        exit 1
    fi

    if [[ -z "${CHAIN_ID:-}" ]]; then
        print_error "CHAIN_ID environment variable is required"
        echo "   Example: CHAIN_ID=12345"
        exit 1
    fi

    # Set default deployment type
    DEPLOYMENT_TYPE="${DEPLOYMENT_TYPE:-canonical}"

    # Validate version format
    if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        print_error "VERSION must be in format X.Y.Z (e.g., 1.4.1)"
        exit 1
    fi

    # Validate chain ID format
    if [[ ! "$CHAIN_ID" =~ ^[0-9]+$ ]]; then
        print_error "CHAIN_ID must be a numeric string"
        exit 1
    fi
}

# Check if version directory exists
check_version_exists() {
    local version_dir="$ASSETS_DIR/v$VERSION"
    
    if [[ ! -d "$version_dir" ]]; then
        print_error "Version directory does not exist: $version_dir"
        echo "   Available versions:"
        
        if [[ -d "$ASSETS_DIR" ]]; then
            for dir in "$ASSETS_DIR"/v*; do
                if [[ -d "$dir" ]]; then
                    local version_name=$(basename "$dir" | sed 's/^v//')
                    echo "     - $version_name"
                fi
            done | sort
        fi
        exit 1
    fi

    echo "$version_dir"
}

# Check if jq is available
check_jq() {
    if ! command -v jq &> /dev/null; then
        print_error "jq is required but not installed"
        echo "   Please install jq:"
        echo "   - macOS: brew install jq"
        echo "   - Ubuntu/Debian: sudo apt-get install jq"
        echo "   - CentOS/RHEL: sudo yum install jq"
        exit 1
    fi
}

# Add chain ID to a JSON file
add_chain_id_to_file() {
    local file_path="$1"
    local chain_id="$2"
    local deployment_type="$3"
    local file_name=$(basename "$file_path")

    # Check if file exists and is readable
    if [[ ! -r "$file_path" ]]; then
        print_error "Cannot read file: $file_path"
        return 1
    fi

    # Check if file is valid JSON
    if ! jq empty "$file_path" 2>/dev/null; then
        print_error "Invalid JSON in file: $file_path"
        return 1
    fi

    # Check if networkAddresses exists
    if ! jq -e '.networkAddresses' "$file_path" >/dev/null 2>&1; then
        print_warning "No networkAddresses found in $file_name"
        return 1
    fi

    # Check if chain ID already exists
    if jq -e ".networkAddresses.\"$chain_id\"" "$file_path" >/dev/null 2>&1; then
        print_warning "Chain ID $chain_id already exists in $file_name"
        return 1
    fi

    # Create a temporary file
    local temp_file=$(mktemp)
    
    # Add the chain ID to networkAddresses
    if jq ".networkAddresses.\"$chain_id\" = \"$deployment_type\"" "$file_path" > "$temp_file"; then
        # Replace original file with updated content
        mv "$temp_file" "$file_path"
        print_success "Added chain ID $chain_id -> $deployment_type to $file_name"
        return 0  # Return 0 for success
    else
        print_error "Failed to update $file_name"
        rm -f "$temp_file"
        return 2  # Return 2 for error
    fi
}

# Main function
main() {
    echo "🚀 Safe Deployment Chain ID Adder (Bash)"
    echo "========================================="

    # Validate environment
    validate_environment
    
    print_info "Configuration:"
    echo "   Version: $VERSION"
    echo "   Chain ID: $CHAIN_ID"
    echo "   Deployment Type: $DEPLOYMENT_TYPE"
    echo ""

    # Check if jq is available
    check_jq

    # Check version exists
    local version_dir
    version_dir=$(check_version_exists)
    print_success "Found version directory: $version_dir"

    # Get all JSON files
    local asset_files=()
    if [[ -d "$version_dir" ]]; then
        while IFS= read -r -d '' file; do
            asset_files+=("$file")
        done < <(find "$version_dir" -name "*.json" -print0)
    fi

    local file_count=${#asset_files[@]}
    print_info "Found $file_count asset files"

    local success_count=0
    local skipped_count=0
    local error_count=0

    # Process each asset file
    for file_path in "${asset_files[@]}"; do
        local file_name=$(basename "$file_path")
        print_file "Processing: $file_name"
        
        local result
        add_chain_id_to_file "$file_path" "$CHAIN_ID" "$DEPLOYMENT_TYPE"
        result=$?
        
        case $result in
            0) ((success_count++)) ;;
            1) ((skipped_count++)) ;;
            2) ((error_count++)) ;;
        esac
    done

    # Summary
    echo ""
    print_info "Summary:"
    echo "   ✅ Successfully updated: $success_count files"
    echo "   ⏭️  Skipped: $skipped_count files"
    echo "   ❌ Errors: $error_count files"
    
    if [[ $error_count -gt 0 ]]; then
        echo ""
        print_error "Some files had errors. Please check the output above."
        exit 1
    elif [[ $success_count -gt 0 ]]; then
        echo ""
        print_success "Successfully added chain ID to all asset files!"
    else
        echo ""
        print_warning "No files were updated (chain ID may already exist in all files)."
    fi
}

# Run the script
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
