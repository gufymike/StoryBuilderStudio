#!/usr/bin/env bash
# Copyright (c) 2026 Mike Ramirez
# SPDX-License-Identifier: MIT

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OS_NAME="$(uname -s)"

# Detect if running from inside a macOS .app bundle
if [[ "${SCRIPT_DIR}" == *".app/Contents/Resources/scripts" ]]; then
    APP_BUNDLE="${SCRIPT_DIR%/Contents/Resources/scripts}"
    cd /tmp
    rm -rf "${APP_BUNDLE}"
    echo "[SUCCESS] Removed macOS app bundle: ${APP_BUNDLE}"
    exit 0
fi

if [ -z "${PREFIX:-}" ]; then
    if [ "$OS_NAME" = "Darwin" ]; then
        PREFIX="${HOME}/Applications"
    elif [ "$(basename "${SCRIPT_DIR}")" = "bin" ]; then
        PREFIX="$(dirname "${SCRIPT_DIR}")"
    elif [ "$(basename "${SCRIPT_DIR}")" = "StoryBuilderStudio" ] && [ "$(basename "$(dirname "${SCRIPT_DIR}")")" = "share" ]; then
        PREFIX="$(dirname "$(dirname "${SCRIPT_DIR}")")"
    else
        PREFIX="${HOME}/.local"
    fi
fi

REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUILD_DIR="${BUILD_DIR:-${REPO_ROOT}/build}"

cd /tmp

if [ -f "${BUILD_DIR}/install_manifest.txt" ]; then
    echo "[INFO] Removing installed files listed in ${BUILD_DIR}/install_manifest.txt..."
    while IFS= read -r file; do
        if [ -n "${file}" ] && [ -e "${file}" ]; then
            rm -f "${file}"
            echo "  Removed: ${file}"
        fi
    done < "${BUILD_DIR}/install_manifest.txt"
fi

if [ "$OS_NAME" = "Darwin" ]; then
    rm -rf "${PREFIX}/appStoryBuilderStudio.app"
else
    rm -f "${PREFIX}/bin/appStoryBuilderStudio"
    rm -f "${PREFIX}/bin/run.sh" "${PREFIX}/bin/storybuilderstudio.sh"
    rm -f "${PREFIX}/bin/uninstall.sh"
    rm -f "${PREFIX}/bin/README.md" "${PREFIX}/bin/LICENSE"
    rm -rf "${PREFIX}/bin/docs" "${PREFIX}/bin/plugins/drivers"
    rm -f "${PREFIX}/share/applications/StoryBuilderStudio.desktop"
    rm -f "${PREFIX}/share/icons/hicolor/256x256/apps/storybuilderstudio.png"
    rm -rf "${PREFIX}/share/doc/StoryBuilderStudio"
    rm -rf "${PREFIX}/share/StoryBuilderStudio"

    rmdir --ignore-fail-on-non-empty "${PREFIX}/bin/plugins/drivers" 2>/dev/null || true
    rmdir --ignore-fail-on-non-empty "${PREFIX}/bin/plugins" 2>/dev/null || true
    rmdir --ignore-fail-on-non-empty "${PREFIX}/bin" 2>/dev/null || true

    if command -v update-desktop-database >/dev/null 2>&1 && [ -d "${PREFIX}/share/applications" ]; then
        update-desktop-database "${PREFIX}/share/applications" || true
    fi
    if command -v gtk-update-icon-cache >/dev/null 2>&1 && [ -d "${PREFIX}/share/icons/hicolor" ]; then
        gtk-update-icon-cache -f -t "${PREFIX}/share/icons/hicolor" || true
    fi
fi

echo "[SUCCESS] Story Builder Studio uninstalled."
