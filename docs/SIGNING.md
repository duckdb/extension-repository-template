# Extension Signing and Security

This document explains how DuckDB extension signing works and how to implement it in your repository.

## Overview

DuckDB uses RSA-based cryptographic signing to ensure the integrity and authenticity of extensions. Each extension repository has a public/private key pair:

- **Private Key**: Used to sign extensions (kept secret)
- **Public Key**: Published in `.well-known/duckdb-extension-repo.json` and used by DuckDB to verify signatures

## Key Generation

### Generate a New RSA Key Pair

```bash
# Generate a 4096-bit RSA private key
openssl genrsa -out duckdb_private_key.pem 4096

# Extract the public key
openssl rsa -in duckdb_private_key.pem -pubout -out duckdb_public_key.pem

# View the public key
cat duckdb_public_key.pem
```

### Key Security

```bash
# Store the private key securely
mkdir -p ~/.ssh
mv duckdb_private_key.pem ~/.ssh/
chmod 600 ~/.ssh/duckdb_private_key.pem

# Never commit private keys to git
echo "duckdb_private_key.pem" >> .gitignore
```

## Repository Metadata

The `.well-known/duckdb-extension-repo.json` file contains your repository's public key:

```json
{
  "version": 1,
  "repository_url": "https://your-domain.com",
  "signature_keys": [
    "-----BEGIN PUBLIC KEY-----\nMIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8A...\n-----END PUBLIC KEY-----"
  ]
}
```

The public key must be in PEM format with newlines escaped as `\n`.

### Formatting the Public Key

Convert your public key to the correct format:

```bash
# View the raw public key
cat duckdb_public_key.pem

# Format for JSON (escape newlines)
cat duckdb_public_key.pem | jq -R -s '.' | jq -r '.' > key.json

# Or manually format it
cat duckdb_public_key.pem | sed ':a;N;$!ba;s/\n/\\n/g'
```

## Signing Extensions

### Manual Signing Process

The signing process involves:

1. **Compress** the extension file with gzip
2. **Sign** the compressed file with your private key
3. **Place** the signed file in the correct directory structure

### Using the Signing Script

```bash
./scripts/sign-extension.sh \
  /path/to/extension.duckdb_extension \
  v2.0.1 \
  osx_arm64 \
  ~/.ssh/duckdb_private_key.pem
```

### Manual Signing

If you prefer to sign manually:

```bash
# 1. Compress the extension
gzip -c my_extension.duckdb_extension > my_extension.duckdb_extension.gz

# 2. Sign the compressed file
openssl dgst -sha256 -sign ~/.ssh/duckdb_private_key.pem \
  my_extension.duckdb_extension.gz > my_extension.duckdb_extension.gz.sig

# 3. Place both files in the correct directory
mkdir -p v2.0.1/osx_arm64
mv my_extension.duckdb_extension.gz v2.0.1/osx_arm64/
mv my_extension.duckdb_extension.gz.sig v2.0.1/osx_arm64/
```

## Verification Process

DuckDB performs the following steps when loading an extension:

1. **Fetch** the extension from your repository's `.well-known/duckdb-extension-repo.json`
2. **Download** the extension binary (`.duckdb_extension.gz`)
3. **Verify** the signature using the public key
4. **Decompress** the extension
5. **Load** the extension into the running DuckDB instance

### Manual Verification

You can verify a signature manually:

```bash
# Verify the signature
openssl dgst -sha256 -verify duckdb_public_key.pem \
  -signature v2.0.1/osx_arm64/my_extension.duckdb_extension.gz.sig \
  v2.0.1/osx_arm64/my_extension.duckdb_extension.gz

# Output: "Verified OK" means the signature is valid
```

## Security Best Practices

### 1. Key Rotation

Periodically rotate your keys:

```bash
# Generate new keys
openssl genrsa -out duckdb_private_key_v2.pem 4096
openssl rsa -in duckdb_private_key_v2.pem -pubout -out duckdb_public_key_v2.pem

# Update .well-known/duckdb-extension-repo.json with the new public key
# Re-sign all extensions with the new key
```

### 2. Access Control

Limit access to the private key:

```bash
# Only your CI/CD system should have access
chmod 600 ~/.ssh/duckdb_private_key.pem

# Use environment variables or secrets management
export DUCKDB_SIGN_KEY="~/.ssh/duckdb_private_key.pem"
```

### 3. Automated Signing in CI/CD

Example GitHub Actions workflow:

```yaml
name: Sign and Release Extension

on:
  release:
    types: [created]

jobs:
  sign-extension:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Sign extension
        env:
          SIGN_KEY: ${{ secrets.DUCKDB_SIGN_KEY }}
        run: |
          echo "$SIGN_KEY" > /tmp/key.pem
          ./scripts/sign-extension.sh \
            build/my_extension.duckdb_extension \
            ${{ github.ref_name }} \
            linux_amd64 \
            /tmp/key.pem
      
      - name: Upload to repository
        run: |
          # Upload signed extension to your server
          rsync -av v${{ github.ref_name }}/ user@your-domain.com:/var/www/extensions/
```

### 4. Key Backup and Recovery

Maintain secure backups:

```bash
# Encrypt and backup your private key
openssl enc -aes-256-cbc -salt -in duckdb_private_key.pem -out duckdb_private_key.pem.enc

# Store the backup securely (password manager, secure storage, etc.)
# To recover:
openssl enc -aes-256-cbc -d -in duckdb_private_key.pem.enc -out duckdb_private_key.pem
```

## Troubleshooting

### Signature Verification Fails

```bash
# 1. Verify the public key matches the private key
openssl rsa -in duckdb_private_key.pem -pubout | diff - duckdb_public_key.pem

# 2. Check the signature file exists
ls v2.0.1/osx_arm64/my_extension.duckdb_extension.gz.sig

# 3. Verify the compression
gunzip -t v2.0.1/osx_arm64/my_extension.duckdb_extension.gz
```

### Key Mismatch Error

```bash
# This means the public key in .well-known/ doesn't match what signed the extension
# Solution: Re-sign with the correct key or update .well-known/ with the matching public key
```

### "Invalid Signature" in DuckDB

```sql
-- Check which repository is being used
SELECT * FROM duckdb_databases();

-- Verify the repository configuration
SELECT * FROM duckdb_settings() WHERE setting = 'custom_extension_repository';

-- Try clearing the extension cache
PRAGMA clear_extension_cache;
```

## Advanced: Multiple Keys

For large repositories, consider using multiple key pairs per extension or version:

```json
{
  "url": "https://your-domain.com",
  "signing_keys": {
    "current": "-----BEGIN PUBLIC KEY-----\n...\n-----END PUBLIC KEY-----",
    "legacy": "-----BEGIN PUBLIC KEY-----\n...\n-----END PUBLIC KEY-----"
  }
}
```

## Resources

- [OpenSSL Documentation](https://www.openssl.org/docs/)
- [RSA Cryptography Basics](https://en.wikipedia.org/wiki/RSA_(cryptosystem))
- [DuckDB Security Documentation](https://duckdb.org/docs/guides/security.html)
- [Extension Template Repository](https://github.com/duckdb/extension-template)
