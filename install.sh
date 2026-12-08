#!/usr/bin/env bash
set -e

REPO="EORScopeZ/lumenMac"
MANIFEST="https://raw.githubusercontent.com/$REPO/main/version.json"
DIR="$HOME/Lumen"

bold=$'\e[1m'
dim=$'\e[2m'
reset=$'\e[0m'
green=$'\e[32m'
red=$'\e[31m'

print_banner() {
    echo
    echo "  ██╗     ██╗   ██╗███╗   ███╗███████╗███╗   ██╗"
    echo "  ██║     ██║   ██║████╗ ████║██╔════╝████╗  ██║"
    echo "  ██║     ██║   ██║██╔████╔██║█████╗  ██╔██╗ ██║"
    echo "  ██║     ██║   ██║██║╚██╔╝██║██╔══╝  ██║╚██╗██║"
    echo "  ███████╗╚██████╔╝██║ ╚═╝ ██║███████╗██║ ╚████║"
    echo "  ╚══════╝ ╚═════╝ ╚═╝     ╚═╝╚══════╝╚═╝  ╚═══╝"
    echo
}

step()  { echo "  ${bold}→${reset} $*"; }
ok()    { echo "  ${green}✓${reset} $*"; }
fail()  { echo "  ${red}✗${reset} $*" >&2; exit 1; }

print_banner

mkdir -p "$DIR/modules" "$DIR/workspace" "$DIR/autoexec"

step "Fetching latest version..."
json=$(curl -fsSL "$MANIFEST" 2>/dev/null) || fail "Could not reach $MANIFEST"

version=$(echo "$json" | python3 -c "import sys,json; print(json.load(sys.stdin)['CurrentVersion'])")
dylib_url=$(echo "$json" | python3 -c "import sys,json; print(json.load(sys.stdin)['DylibURL'])")
app_url=$(echo "$json" | python3 -c "import sys,json; print(json.load(sys.stdin).get('AppURL',''))" 2>/dev/null || true)

echo "  ${dim}v$version${reset}"

step "Downloading Lumen.dylib..."
curl -fsSL "$dylib_url" -o "$DIR/modules/Lumen.dylib"
echo "$json" > "$DIR/modules/update.json"
ok "~/Lumen/modules/Lumen.dylib"

if [ -n "$app_url" ]; then
    step "Downloading Lumen.app..."
    tmp=$(mktemp -d)
    curl -fsSL "$app_url" -o "$tmp/Lumen.zip"
    ditto -x -k "$tmp/Lumen.zip" "$tmp/app"
    bundle=$(find "$tmp/app" -name "*.app" -maxdepth 2 | head -1)
    [ -n "$bundle" ] || fail "Could not find .app in archive"
    rm -rf /Applications/Lumen.app
    cp -r "$bundle" /Applications/
    rm -rf "$tmp"
    ok "/Applications/Lumen.app"
fi

echo
echo "  ${dim}Note: DYLD injection requires SIP library validation to be disabled."
echo "  Boot into Recovery → Terminal and run:"
echo "    csrutil enable --without library-validation${reset}"
echo
ok "${bold}Done.${reset} Open Lumen from Applications."
echo
