#!/bin/bash
# Sign and place a DuckDB extension in the repository structure
#
# Usage: ./scripts/sign-extension.sh <extension-file> <version> <platform> <private-key>
#
# Example:
#   ./scripts/sign-extension.sh build/my_extension.duckdb_extension v2.0.1 osx_arm64 ~/.ssh/duckdb_private_key.pem

set -e

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Parse arguments
if [ $# -ne 4 ]; then
    echo -e "${RED}Error: Invalid number of arguments${NC}"
    echo ""
    echo "Usage: $0 <extension-file> <version> <platform> <private-key>"
    echo ""
    echo "Arguments:"
    echo "  extension-file    Path to the .duckdb_extension file"
    echo "  version          DuckDB version (e.g., v2.0.1)"
    echo "  platform         Target platform (e.g., osx_arm64, linux_amd64)"
    echo "  private-key      Path to the private RSA key for signing"
    echo ""
    echo "Example:"
    echo "  $0 build/my_extension.duckdb_extension v2.0.1 osx_arm64 ~/.ssh/duckdb_private_key.pem"
    exit 1
fi

EXTENSION_FILE="$1"
VERSION="$2"
PLATFORM="$3"
PRIVATE_KEY="$4"

# Resolve paths
EXTENSION_FILE=$(cd "$(dirname "$EXTENSION_FILE")" && pwd)/$(basename "$EXTENSION_FILE")
PRIVATE_KEY="${PRIVATE_KEY/#\~/$HOME}"

# Validate inputs
if [ ! -f "$EXTENSION_FILE" ]; then
    echo -e "${RED}Error: Extension file not found: $EXTENSION_FILE${NC}"
    exit 1
fi

if [ ! -f "$PRIVATE_KEY" ]; then
    echo -e "${RED}Error: Private key not found: $PRIVATE_KEY${NC}"
    exit 1
fi

# Extract extension name
EXTENSION_NAME=$(basename "$EXTENSION_FILE" .duckdb_extension)

# Create target directory
TARGET_DIR="$VERSION/$PLATFORM"
mkdir -p "$TARGET_DIR"

# Compressed extension path
COMPRESSED_FILE="$TARGET_DIR/${EXTENSION_NAME}.duckdb_extension.gz"
SIGNATURE_FILE="${COMPRESSED_FILE}.sig"

echo -e "${YELLOW}Signing DuckDB Extension${NC}"
echo "  Extension:    $EXTENSION_NAME"
echo "  Source:       $EXTENSION_FILE"
echo "  Version:      $VERSION"
echo "  Platform:     $PLATFORM"
echo "  Private Key:  $PRIVATE_KEY"
echo ""

# Step 1: Compress the extension
echo -e "${YELLOW}Step 1: Compressing extension...${NC}"
if gzip -c "$EXTENSION_FILE" > "$COMPRESSED_FILE"; then
    echo -e "${GREEN}✓ Compressed: $COMPRESSED_FILE${NC}"
else
    echo -e "${RED}✗ Failed to compress extension${NC}"
    exit 1
fi

# Step 2: Sign the compressed file
echo -e "${YELLOW}Step 2: Signing compressed file...${NC}"
if openssl dgst -sha256 -sign "$PRIVATE_KEY" "$COMPRESSED_FILE" > "$SIGNATURE_FILE"; then
    echo -e "${GREEN}✓ Signed: $SIGNATURE_FILE${NC}"
else
    echo -e "${RED}✗ Failed to sign extension${NC}"
    rm -f "$COMPRESSED_FILE" "$SIGNATURE_FILE"
    exit 1
fi

# Step 3: Verify the signature
echo -e "${YELLOW}Step 3: Verifying signature...${NC}"

# Extract public key from private key temporarily for verification
TEMP_PUBLIC_KEY=$(mktemp)
if openssl rsa -in "$PRIVATE_KEY" -pubout -out "$TEMP_PUBLIC_KEY" 2>/dev/null; then
    if openssl dgst -sha256 -verify "$TEMP_PUBLIC_KEY" -signature "$SIGNATURE_FILE" "$COMPRESSED_FILE" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Signature verified successfully${NC}"
    else
        echo -e "${RED}✗ Signature verification failed${NC}"
        rm -f "$COMPRESSED_FILE" "$SIGNATURE_FILE" "$TEMP_PUBLIC_KEY"
        exit 1
    fi
    rm -f "$TEMP_PUBLIC_KEY"
else
    echo -e "${YELLOW}⚠ Warning: Could not extract public key for verification${NC}"
fi

# Summary
echo ""
echo -e "${GREEN}✓ Extension successfully signed and placed${NC}"
echo ""
echo "Files created:"
echo "  - $COMPRESSED_FILE"
echo "  - $SIGNATURE_FILE"
echo ""
echo "Directory structure:"
echo "  $VERSION/"
echo "  └── $PLATFORM/"
echo "      ├── ${EXTENSION_NAME}.duckdb_extension.gz"
echo "      └── ${EXTENSION_NAME}.duckdb_extension.gz.sig"
echo ""
echo "Next steps:"
echo "  1. Verify the .well-known/duckdb-extension-repo.json is configured"
echo "  2. Deploy this directory to your domain with HTTPS"
echo "  3. Test with: SET custom_extension_repository = 'your-domain.com';"
