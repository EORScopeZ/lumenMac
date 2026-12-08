# Lumen — macOS

Roblox executor for macOS (Apple Silicon).

## Requirements

- macOS 13+ on Apple Silicon
- SIP library validation disabled

To disable library validation, boot into Recovery Mode and run:
```
csrutil enable --without library-validation
```

## Install

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/EORScopeZ/lumenMac/main/install.sh)
```

This downloads the dylib to `~/Lumen/modules/` and installs `Lumen.app` to `/Applications/`.

## Usage

1. Open Roblox and join a game
2. Open Lumen from Applications
3. Click **Inject**
4. Paste or write a script in the editor and press **Execute**

## Building from source

Requires Xcode Command Line Tools and CMake.

```bash
git clone --recurse-submodules https://github.com/EORScopeZ/lumenMac
cd lumenMac/module
./build_deps.sh
cmake -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build -j$(sysctl -n hw.logicalcpu)
```

For the app:
```bash
cd ../bootstrapper
swift build -c release
```

Releases are built automatically via GitHub Actions on every `v*` tag.
