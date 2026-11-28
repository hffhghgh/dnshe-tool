
#!/usr/bin/env bash
set -Eeuo pipefail

APP_NAME="dnshe-tool"
INSTALLER_VERSION="1.1.0"
VERSION="v1.0.0"
PREFIX_OVERRIDE=""

BASE_URL="https://github.com/hffhghgh/dnshe-tool/releases/download"

usage() {
    cat <<EOF
dnshe-tool installer ${INSTALLER_VERSION}

Usage:
  install.sh [options]

Options:
  --uninstall          Remove installed binary
  --prefix PATH        Set installation directory
  --version VERSION    Select release version
  --version            Show installer version
  --help               Show help

Examples:
  ./install.sh
  ./install.sh --version v1.0.0
  ./install.sh --prefix "\$HOME/.local/bin"
  ./install.sh --uninstall
  curl -fsSL URL | bash -s -- --version v1.0.0
EOF
}

UNINSTALL=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --uninstall)
            UNINSTALL=true
            shift
            ;;
        --prefix)
            [[ $# -ge 2 ]] || { echo "Missing prefix path"; exit 1; }
            PREFIX_OVERRIDE="$2"
            shift 2
            ;;
        --version)
            if [[ $# -ge 2 && "$2" != -* ]]; then
                VERSION="$2"
                shift 2
            else
                echo "Installer version: $INSTALLER_VERSION"
                exit 0
            fi
            ;;
        --help|-h)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

OS="$(uname -s)"
ARCH="$(uname -m)"

# Detect platform
if [[ -n "${TERMUX_VERSION:-}" ]] || [[ "${PREFIX:-}" == *com.termux* ]]; then
    PLATFORM="termux"
    DEFAULT_PREFIX="${PREFIX}/bin"
elif [[ "$OS" == "Linux" ]]; then
    PLATFORM="linux"
    DEFAULT_PREFIX="/usr/local/bin"
else
    echo "Unsupported OS: $OS"
    exit 1
fi

INSTALL_DIR="${PREFIX_OVERRIDE:-$DEFAULT_PREFIX}"
BINARY_PATH="${INSTALL_DIR}/${APP_NAME}"

# Uninstall
if [[ "$UNINSTALL" == true ]]; then
    echo "Uninstalling ${APP_NAME}..."

    if [[ ! -e "$BINARY_PATH" ]]; then
        echo "Binary not found: $BINARY_PATH"
        exit 1
    fi

    if [[ "$PLATFORM" == "linux" && ! -w "$INSTALL_DIR" ]]; then
        sudo rm -f "$BINARY_PATH"
    else
        rm -f "$BINARY_PATH"
    fi

    echo "Uninstallation completed."
    exit 0
fi

# Architecture
case "$ARCH" in
    x86_64|amd64)
        PACKAGE="dnshe-tool-linux-x64.tar.gz"
        ;;
    aarch64|arm64)
        PACKAGE="dnshe-tool-linux-arm64.tar.gz"
        ;;
    *)
        echo "Unsupported architecture: $ARCH"
        exit 1
        ;;
esac

echo "===================================="
echo " Installing ${APP_NAME} ${VERSION}"
echo "===================================="
echo "Platform: $PLATFORM"
echo "Architecture: $ARCH"
echo "Prefix: $INSTALL_DIR"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

DOWNLOAD_URL="${BASE_URL}/${VERSION}/${PACKAGE}"

# Download
echo "[1/4] Downloading..."

if command -v curl >/dev/null 2>&1; then
    curl -fL --progress-bar "$DOWNLOAD_URL" \
        -o "$TMP_DIR/$PACKAGE"
elif command -v wget >/dev/null 2>&1; then
    wget -q "$DOWNLOAD_URL" -O "$TMP_DIR/$PACKAGE"
else
    echo "Install curl or wget first."
    exit 1
fi

# Extract
echo "[2/4] Extracting..."
tar -xzf "$TMP_DIR/$PACKAGE" -C "$TMP_DIR"

BINARY="$(find "$TMP_DIR" -type f -name "$APP_NAME" -print -quit)"

if [[ -z "$BINARY" ]]; then
    echo "Error: Binary not found in archive."
    exit 1
fi

# Install
echo "[3/4] Installing..."
if [[ "$PLATFORM" == "linux" && ! -w "$INSTALL_DIR" ]]; then
    sudo mkdir -p "$INSTALL_DIR"
    sudo install -m 755 "$BINARY" "$BINARY_PATH"
else
    mkdir -p "$INSTALL_DIR"
    install -m 755 "$BINARY" "$BINARY_PATH"
fi

# Verify
echo "[4/4] Verifying..."

if [[ ! -x "$BINARY_PATH" ]]; then
    echo "Installation failed."
    exit 1
fi

echo
echo "===================================="
echo " Installation completed!"
echo "===================================="
echo "Binary: $BINARY_PATH"
echo "Version: $VERSION"
echo
echo "Run:"
echo "  $APP_NAME --help"
echo
