#!/bin/bash
###############################################################################
# PURPOSE: Automate the build process for IPFire packages (.ipfire).
#          Uses a staging area to map the new repository structure.
#          Logic: Stage -> Generate Backup -> Generate Manifest -> Pack.
#
# HISTORY:
# 2026-03-17 | v1.2.0 | Hybrid Build Logic for Jon Murphy's structure.
###############################################################################

# 1. Initialize variables first
DEBUG="${DEBUG:-false}"
NAME="rpz"
VERSION="1.20"
AUTHOR="H&M"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="${REPO_ROOT}/build"
MANIFEST="${REPO_ROOT}/ROOTFILES"
PACKAGE_NAME="${NAME}-v${VERSION}.ipfire"
PAYLOAD_NAME="files.tar.xz"

# 2. Define functions

setup_staging_area() {
    # Pseudocode: Initial staging of static files from Jon Murphy's structure
    # 1. Clear and recreate a temporary staging directory.
    # 2. Map CGI scripts, sbin binaries, and language files to system paths.
    # 3. Export the path for other functions to use as the simulated root.
    local staging="${REPO_ROOT}/src_staging"
    rm -rf "$staging" && mkdir -p "$staging"

    # Map static assets
    mkdir -p "$staging/srv/web/ipfire/cgi-bin"
    cp -r "${REPO_ROOT}/html/cgi-bin/." "$staging/srv/web/ipfire/cgi-bin/"
    mkdir -p "$staging/usr/sbin"
    cp "${REPO_ROOT}/config/rpz/"rpz-* "$staging/usr/sbin/" 2>/dev/null
    mkdir -p "$staging/var/ipfire/addon-lang"
    cp "${REPO_ROOT}/config/rpz/"*.pl "$staging/var/ipfire/addon-lang/"

    export FINAL_SRC="$staging"
}

generate_backup_includes() {
    # Pseudocode: 
    # 1. Identify the staging backup directory.
    # 2. Dynamically scan staging for directories known to hold persistent data.
    # 3. Strip the staging prefix to create absolute system paths for the backup engine.
    # Official paths from Jon Murphy's v1.20 include file
    #{
    #    "/var/ipfire/dns/rpz/*"
    #    "/etc/unbound/zonefiles/allow.rpz"
    #    "/etc/unbound/zonefiles/block.rpz"
    #    "/etc/unbound/local.d/*rpz.conf"
    
    local backup_include_dir="$FINAL_SRC/var/ipfire/backup/addons/includes"
    local backup_file="${backup_include_dir}/${NAME}"

    [ "${DEBUG}" = true ] && printf "[DEBUG] Dynamically scanning staging for backup includes...\n"
    
    mkdir -p "${backup_include_dir}"
    : > "${backup_file}"

    # DYNAMIC SCAN: Check for directories that contain user-generated/persistent data
    # We scan etc/unbound/ and var/ipfire/dns/ inside staging
    for data_path in "etc/unbound" "var/ipfire/dns/rpz"; do
        if [ -d "$FINAL_SRC/$data_path" ]; then
            [ "${DEBUG}" = true ] && printf "[DEBUG] Adding files from %s to backup list\n" "$data_path"
            find "$FINAL_SRC/$data_path" -type f | sed "s|${FINAL_SRC}|/|" >> "${backup_file}"
        fi
    done
    
    # Remove duplicates if any
    sort -u -o "${backup_file}" "${backup_file}"
}

generate_rootfiles() {
    # Pseudocode: use FINAL_SRC staging to generate the final ROOTFILES manifest
    # 1. Create the ROOTFILES header.
    # 2. Run find against the staging area to capture all files, including backup metadata.
    # 3. Sort and strip staging prefixes for the final manifest.
    printf "# %s manifest\n# Generated: %s\n\n" "$NAME" "$(date)" > "$MANIFEST"
    
    # This command now captures var/ipfire/backup/addons/includes/rpz
    find "$FINAL_SRC" -type f | sed "s|${FINAL_SRC}/||" | sort >> "$MANIFEST"
}

sanitize_build_perms() {
    # Pseudocode: 
    # 1. Apply global read permissions to all staged files/folders.
    # 2. Grant 755 (executable) permissions to CGI scripts and system binaries.
    
    [ "${DEBUG}" = true ] && printf "[DEBUG] Sanitizing staging permissions...\n"
    find "$FINAL_SRC" -type d -exec chmod 755 {} +
    find "$FINAL_SRC" -type f -exec chmod 644 {} +
    
    # Restore execution bits for specific paths
    [ -d "$FINAL_SRC/srv/web/ipfire/cgi-bin" ] && chmod 755 "$FINAL_SRC/srv/web/ipfire/cgi-bin/"*
    [ -d "$FINAL_SRC/usr/sbin" ] && chmod 755 "$FINAL_SRC/usr/sbin/"*
}

build_package() {
    # Pseudocode: 
    # 1. Compress the staged files into a .tar.xz payload using numeric-owner.
    # 2. Wrap the payload, manifest, and control scripts into the final .ipfire archive.
    # 3. Store the final package in the designated builds/ folder.
    # 4. Clean up the staging area and temporary payload.
    
    [ ! -d "$BUILD_DIR" ] && mkdir -p "$BUILD_DIR"
    cd "${REPO_ROOT}" || exit 1

    # Create the internal payload
    tar --numeric-owner -cJf "${BUILD_DIR}/${PAYLOAD_NAME}" -C "$FINAL_SRC" .
    
    # Assemble the .ipfire package using control scripts from Jon's source
    local ctrl_src="${REPO_ROOT}/src/paks/rpz"
    tar -cvf "${BUILD_DIR}/${PACKAGE_NAME}" \
        -C "$ctrl_src" install.sh update.sh uninstall.sh \
        -C "${REPO_ROOT}" ROOTFILES \
        -C "${BUILD_DIR}" "${PAYLOAD_NAME}"
    
    # Final cleanup
    rm -f "${BUILD_DIR}/${PAYLOAD_NAME}"
    rm -rf "$FINAL_SRC"
}

generate_checksum() {
    # Pseudocode: Calculate the SHA256 hash of the generated .ipfire file for integrity verification.
    sha256sum "${BUILD_DIR}/${PACKAGE_NAME}" > "${BUILD_DIR}/${PACKAGE_NAME}.sha256"
}

check_rootfiles() {
    # Pseudocode: 
    # 1. Check if ROOTFILES exists.
    # 2. Check if ROOTFILES is not empty.
    # 3. Verify each listed path exists physically.
    
    [ "${DEBUG}" = true ] && printf "[DEBUG] [%s v%s] Starting integrity checks...\n" "${AUTHOR}" "${VERSION}"

    # Edge Case 1: ROOTFILES missing
    if [ ! -f "${MANIFEST}" ]; then
        printf "ERROR: Manifest file %s not found in current directory.\n" "${MANIFEST}"
        exit 1
    fi

    # Edge Case 2: ROOTFILES is empty
    if [ ! -s "${MANIFEST}" ]; then
        printf "ERROR: Manifest file %s is empty. Build aborted.\n" "${MANIFEST}"
        exit 1
    fi

    # Edge Case 3: Verify content vs physical files
    while IFS= read -r line || [ -n "${line}" ]; do
        [[ "${line}" =~ ^#.* ]] && continue # Skip comments
        [[ -z "${line}" ]] && continue      # Skip empty lines
        
        if [ ! -e "${FINAL_SRC}/${line}" ]; then
            printf "ERROR: File listed in %s DOES NOT EXIST: %s\n" "${MANIFEST}" "${line}"
            exit 1
        fi
    done < "${MANIFEST}"
}

# 3. Execution logic
setup_staging_area         # 1. Create the system tree in staging
generate_backup_includes   # 2. Create the dynamic backup file INSIDE staging - to be included in manifest
generate_rootfiles         # 3. Generate ROOTFILES (with backup/includes file!)
check_rootfiles            # 4. Verify ROOTFILES integrity before packing
sanitize_build_perms       # 5. Fix permissions
build_package              # 6. Archive
generate_checksum          # 7. Security Hash

printf "Build Success: %s/%s | Author: %s\n" "build" "${PACKAGE_NAME}" "${AUTHOR}"