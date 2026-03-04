#!/bin/bash
###############################################################################
# PURPOSE: Automate the build process for IPFire packages (.ipfire).
#          Verifies ROOTFILES integrity, creates the compressed payload,
#          and archives control scripts for Pakfire compatibility.
#
# HISTORY:
# 2026-03-04 | v1.0 | Initial release (H&M) - Basic build logic.
###############################################################################

# Initialize variables first
AUTHOR="H&M"
VERSION="1.0"
DEBUG="${DEBUG:-false}"
PACKAGE_NAME="rpz-1.18.ipfire"
PAYLOAD_NAME="files.tar.xz"

# Define functions
check_rootfiles() {
    # Pseudocode: 
    # 1. Check if ROOTFILES exists.
    # 2. Check if ROOTFILES is not empty.
    # 3. Verify each listed path exists physically.
    
    [ "${DEBUG}" = true ] && printf "[DEBUG] [%s v%s] Starting integrity checks...\n" "${AUTHOR}" "${VERSION}"

    # Edge Case 1: ROOTFILES missing
    if [ ! -f "ROOTFILES" ]; then
        printf "ERROR: Manifest file 'ROOTFILES' not found in current directory.\n"
        exit 1
    fi

    # Edge Case 2: ROOTFILES is empty (touch ROOTFILES)
    if [ ! -s "ROOTFILES" ]; then
        printf "ERROR: Manifest file 'ROOTFILES' is empty. Build aborted.\n"
        exit 1
    fi

    # Edge Case 3: Verify content vs physical files
    while IFS= read -r line || [ -n "${line}" ]; do
        [[ "${line}" =~ ^#.* ]] && continue # Skip comments
        [[ -z "${line}" ]] && continue      # Skip empty lines
        
        if [ ! -e "${line}" ]; then
            printf "ERROR: File listed in manifest DOES NOT EXIST: %s\n" "${line}"
            exit 1
        fi
    done < ROOTFILES

    [ "${DEBUG}" = true ] && printf "[DEBUG] Integrity checks passed.\n"
}

sanitize_permissions() {
    # Pseudocode: Standardize permissions to prevent Pakfire deployment issues
    [ "${DEBUG}" = true ] && printf "[DEBUG] Sanitizing permissions for %s v%s...\n" "${AUTHOR}" "${VERSION}"

    # 1. Standardize Directories to 755 (drwxr-xr-x)
    find . -type d -not -path '*/.*' -exec chmod 755 {} +

    # 2. Standardize Files to 644 (rw-r--r--)
    find . -type f -not -path '*/.*' -exec chmod 644 {} +

    # 3. Restore Executable bits for Binaries and CGI
    # Using specific paths discovered in your ls -ltR
    [ -d "usr/sbin" ] && chmod 755 usr/sbin/rpz-*
    [ -d "srv/web/ipfire/cgi-bin" ] && chmod 755 srv/web/ipfire/cgi-bin/rpz.cgi
    
    # 4. Control Scripts (Package level)
    chmod 755 install.sh update.sh uninstall.sh make-package.sh

    [ "${DEBUG}" = true ] && printf "[DEBUG] Permissions sanitized successfully.\n"
}

build_payload() {
    # Pseudocode: Automatically detect all top-level directories for the payload
    # Excludes hidden directories like .git
    local DIRECTORIES
    
    # Initialize DIRECTORIES by finding all folders in current path
    DIRECTORIES=$(find . -maxdepth 1 -type d -not -path '*/.*' -not -path '.' | sed 's|./||')

    [ "${DEBUG}" = true ] && printf "[DEBUG] Dynamic directory discovery: %s\n" "${DIRECTORIES}"
    [ "${DEBUG}" = true ] && printf "[DEBUG] Creating payload: %s\n" "${PAYLOAD_NAME}"

    # Use the discovered list instead of hardcoded strings
    # shellcheck disable=SC2086
    tar --numeric-owner -cJf "${PAYLOAD_NAME}" ${DIRECTORIES}
}

assemble_package() {
    # Pseudocode: Final assembly of the .ipfire package
    [ "${DEBUG}" = true ] && printf "[DEBUG] Assembling: %s\n" "${PACKAGE_NAME}"
    tar -cvf "${PACKAGE_NAME}" install.sh update.sh uninstall.sh ROOTFILES "${PAYLOAD_NAME}"
}

parse_args() {
    # Pseudocode: Loop through arguments and assign values to variables
    # Based on apache init script structure
    while [[ $# -gt 0 ]]; do
        case "${1}" in
            -D|--debug)
                DEBUG=true
                shift
                ;;
            -n|--name)
                PACKAGE_NAME="${2}"
                shift 2
                ;;
            -p|--payload)
                PAYLOAD_NAME="${2}"
                shift 2
                ;;
            -h|--help)
                printf "Usage: %s [-D|--debug] [-n|--name NAME] [-p|--payload NAME]\n" "$0"
                exit 0
                ;;
            *)
                printf "Error: Unknown argument %s\n" "${1}"
                exit 1
                ;;
        esac
    done
}

# Run parser before logic
parse_args "$@"

# Verification
[ "${DEBUG}" = true ] && printf "[DEBUG] Package: %s | Payload: %s\n" "${PACKAGE_NAME}" "${PAYLOAD_NAME}"

# Execution logic - order is critical!
check_rootfiles        # 1. Validate manifest
sanitize_permissions   # 2. Fix bits (User, Group, Others) BEFORE packing
build_payload          # 3. Create compressed payload with numeric-owner
assemble_package       # 4. Final .ipfire wrap

printf "Build Success: %s | Author: %s | Version: %s\n" "${PACKAGE_NAME}" "${AUTHOR}" "${VERSION}"