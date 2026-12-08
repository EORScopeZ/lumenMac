#!/usr/bin/env bash
# Lumen macOS installer
# Usage: bash install.sh
set -e

REPO="LumenExec/LumenInstall"
MANIFEST_URL="https://raw.githubusercontent.com/${REPO}/refs/heads/main/version.json"
INSTALL_DIR="$HOME/Lumen"
MODULES_DIR="$INSTALL_DIR/modules"
WORKSPACE_DIR="$INSTALL_DIR/workspace"
AUTOEXEC_DIR="$INSTALL_DIR/autoexec"

echo ""
echo "  ██╗     ██╗   ██╗███╗   ███╗███████╗███╗   ██╗"
echo "  ██║     ██║   ██║████╗ ████║██╔════╝████╗  ██║"
echo "  ██║     ██║   ██║██╔████╔██║█████╗  ██╔██╗ ██║"
echo "  ██║     ██║   ██║██║╚██╔╝██║██╔══╝  ██║╚██╗██║"
echo "  ███████╗╚██████╔╝██║ ╚═╝ ██║███████╗██║ ╚████║"
echo "  ╚══════╝ ╚═════╝ ╚═╝     ╚═╝╚══════╝╚═╝  ╚═══╝"
echo ""
echo "  macOS Installer"
echo ""

# 1. Create directories
mkdir -p "$MODULES_DIR" "$WORKSPACE_DIR" "$AUTOEXEC_DIR"
echo "✓ Created ~/Lumen directories"

# 2. Fetch manifest
echo "→ Fetching version manifest..."
MANIFEST=$(curl -fsSL "$MANIFEST_URL" 2>/dev/null) || {
    echo "✗ Could not reach update server."
    echo "  Make sure LumenExec/LumenInstall is set up with a version.json."
    exit 1
}

VERSION=$(echo "$MANIFEST" | python3 -c "import sys,json; print(json.load(sys.stdin)['CurrentVersion'])")
DYLIB_URL=$(echo "$MANIFEST" | python3 -c "import sys,json; print(json.load(sys.stdin)['DylibURL'])")
APP_URL=$(echo "$MANIFEST" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('AppURL',''))" 2>/dev/null || true)

echo "  Version: $VERSION"

# 3. Download dylib
echo "→ Downloading Lumen.dylib..."
curl -fsSL "$DYLIB_URL" -o "$MODULES_DIR/Lumen.dylib"
echo "$MANIFEST" > "$MODULES_DIR/update.json"
echo "✓ Dylib installed at ~/Lumen/modules/Lumen.dylib"

# 4. Download app bundle if provided
if [ -n "$APP_URL" ]; then
    echo "→ Downloading Lumen.app..."
    TMP=$(mktemp -d)
    curl -fsSL "$APP_URL" -o "$TMP/Lumen.zip"
    unzip -q "$TMP/Lumen.zip" -d "$TMP/app"
    # find the .app inside
    APP_BUNDLE=$(find "$TMP/app" -name "*.app" -maxdepth 2 | head -1)
    if [ -n "$APP_BUNDLE" ]; then
        rm -rf "/Applications/Lumen.app"
        cp -r "$APP_BUNDLE" /Applications/
        echo "✓ Lumen.app installed to /Applications"
    fi
    rm -rf "$TMP"
else
    echo "  (No AppURL in manifest — skipping .app install)"
    echo "  Build the app with: cd bootstrapper && swift build -c release"
fi

# 5. SIP note
echo ""
echo "⚠  SIP reminder:"
echo "   DYLD_INSERT_LIBRARIES injection requires SIP to be disabled"
echo "   or Roblox to run without the hardened runtime library validation."
echo "   On Apple Silicon you may need to boot into 1TR and run:"
echo "   csrutil enable --without library-validation"
echo ""
echo "✓ Lumen installed successfully!"
echo "  Open /Applications/Lumen.app to get started."
echo ""
