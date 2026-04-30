#!/bin/bash
# Bistec CLI Installer for macOS/Linux
# Usage: curl -sL https://cli.bistecglobal.com/install.sh | bash

set -e

CDN_URL="https://cli.bistecglobal.com"
INSTALL_DIR="$HOME/.bistec/cli"
BIN_DIR="$HOME/.local/bin"

echo ""
echo "  ██████╗ ██╗███████╗████████╗███████╗ ██████╗"
echo "  ██╔══██╗██║██╔════╝╚══██╔══╝██╔════╝██╔════╝"
echo "  ██████╔╝██║███████╗   ██║   █████╗  ██║     "
echo "  ██╔══██╗██║╚════██║   ██║   ██╔══╝  ██║     "
echo "  ██████╔╝██║███████║   ██║   ███████╗╚██████╗"
echo "  ╚═════╝ ╚═╝╚══════╝   ╚═╝   ╚══════╝ ╚═════╝"
echo ""
echo "  Claude Components Platform - Installer"
echo ""

# Check for Node.js
if ! command -v node &> /dev/null; then
    echo "Error: Node.js is required but not installed."
    echo "Install it from https://nodejs.org/ (v18+)"
    exit 1
fi

NODE_VERSION=$(node -v | sed 's/v//' | cut -d. -f1)
if [ "$NODE_VERSION" -lt 18 ]; then
    echo "Error: Node.js 18+ required. Found: $(node -v)"
    exit 1
fi

if ! command -v npm &> /dev/null; then
    echo "Error: npm is required but not installed."
    exit 1
fi

echo "-> Node.js $(node -v) detected"
echo "-> Installing to $INSTALL_DIR"
echo ""

# Clean previous installation
rm -rf "$INSTALL_DIR"
mkdir -p "$INSTALL_DIR"

# Download CLI bundle from Cloudflare Pages (no GitHub access needed)
echo "-> Downloading CLI..."
curl -sL "$CDN_URL/cli.tar.gz" -o "$INSTALL_DIR/cli.tar.gz"
tar -xzf "$INSTALL_DIR/cli.tar.gz" -C "$INSTALL_DIR"
rm "$INSTALL_DIR/cli.tar.gz"

# Install dependencies
echo "-> Installing dependencies..."
cd "$INSTALL_DIR"
npm install --production --silent 2>/dev/null

# Create bin directory and symlink
mkdir -p "$BIN_DIR"
ln -sf "$INSTALL_DIR/src/index.js" "$BIN_DIR/bistec"
chmod +x "$INSTALL_DIR/src/index.js"

# Add to PATH if needed
SHELL_RC=""
if [ -f "$HOME/.zshrc" ]; then
    SHELL_RC="$HOME/.zshrc"
elif [ -f "$HOME/.bashrc" ]; then
    SHELL_RC="$HOME/.bashrc"
fi

if [ -n "$SHELL_RC" ]; then
    if ! grep -q "$BIN_DIR" "$SHELL_RC" 2>/dev/null; then
        echo "" >> "$SHELL_RC"
        echo "# Bistec CLI" >> "$SHELL_RC"
        echo "export PATH=\"$BIN_DIR:\$PATH\"" >> "$SHELL_RC"
        echo "-> Added $BIN_DIR to PATH in $SHELL_RC"
    fi
fi

echo ""
echo "  Installation complete!"
echo ""
echo "  Next steps:"
echo "    1. Restart your terminal (or run: source $SHELL_RC)"
echo "    2. Configure: bistec config --set tenantId=<your-tenant-id>"
echo "                  bistec config --set clientId=<your-client-id>"
echo "                  bistec config --set apiUrl=https://cli.bistecglobal.com"
echo "    3. Login:     bistec login"
echo "    4. Browse:    bistec list"
echo ""
