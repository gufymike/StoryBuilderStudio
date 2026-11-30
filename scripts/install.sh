#!/usr/bin/env bash
# Copyright (c) 2026 Mike Ramirez
# SPDX-License-Identifier: MIT

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUILD_DIR="${BUILD_DIR:-${REPO_ROOT}/build}"
OS_NAME="$(uname -s)"

if [ "$OS_NAME" = "Darwin" ]; then
    PREFIX="${PREFIX:-${HOME}/Applications}"
else
    PREFIX="${PREFIX:-${HOME}/.local}"
fi

if [ ! -d "${BUILD_DIR}" ]; then
    echo "[ERROR] Build directory not found: ${BUILD_DIR}"
    echo "        Run ./scripts/build.sh first or set BUILD_DIR=/path/to/build."
    exit 1
fi

echo "[INFO] Installing Story Builder Studio from ${BUILD_DIR} to ${PREFIX}..."
cmake --install "${BUILD_DIR}" --prefix "${PREFIX}"



if [ "$OS_NAME" = "Darwin" ]; then
    APP_BUNDLE="${PREFIX}/appStoryBuilderStudio.app"
    MACDEPLOYQT="$(command -v macdeployqt || true)"
    [ -z "$MACDEPLOYQT" ] && command -v brew >/dev/null 2>&1 && MACDEPLOYQT="$(brew --prefix qt@6 2>/dev/null)/bin/macdeployqt"

    if [ -x "$MACDEPLOYQT" ] && [ -d "$APP_BUNDLE" ]; then
        PLUGIN_ARGS=()
        if [ -d "${APP_BUNDLE}/Contents/MacOS/plugins/drivers" ]; then
            for dylib in "${APP_BUNDLE}/Contents/MacOS/plugins/drivers"/*.dylib; do
                [ -e "$dylib" ] && PLUGIN_ARGS+=("-executable=${dylib}")
            done
        fi
        echo "[INFO] Running macdeployqt on ${APP_BUNDLE}..."
        "$MACDEPLOYQT" "$APP_BUNDLE" -qmldir="${REPO_ROOT}/app" "${PLUGIN_ARGS[@]+"${PLUGIN_ARGS[@]}"}" -always-overwrite
    fi
    echo "[SUCCESS] Installed to ${APP_BUNDLE}."
else
    mkdir -p "${PREFIX}/lib"
    for libdir in \
        "${REPO_ROOT}/3rdParty/llama.cpp/build/bin" \
        "${REPO_ROOT}/3rdParty/audio.cpp/build/bin" \
        "${REPO_ROOT}/3rdParty/audio.cpp/build/lib" \
        "${REPO_ROOT}/3rdParty/sherpa-onnx/build/install/lib" \
        "${REPO_ROOT}/3rdParty/stable-diffusion.cpp/build/bin"; do
        if [ -d "$libdir" ]; then
            cp -P "$libdir"/lib*.so* "${PREFIX}/lib/" 2>/dev/null || true
        fi
    done

    if command -v update-desktop-database >/dev/null 2>&1 && [ -d "${PREFIX}/share/applications" ]; then
        update-desktop-database "${PREFIX}/share/applications" || true
    fi
    if command -v gtk-update-icon-cache >/dev/null 2>&1 && [ -d "${PREFIX}/share/icons/hicolor" ]; then
        gtk-update-icon-cache -f -t "${PREFIX}/share/icons/hicolor" || true
    fi
    echo "[SUCCESS] Installed to ${PREFIX}."
    echo "          Ensure ${PREFIX}/bin is in your PATH."
fi
