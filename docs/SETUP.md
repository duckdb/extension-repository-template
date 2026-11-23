# Setup Guide: Creating Your DuckDB 2.0.1+ Extension Repository

This guide walks you through setting up your own DuckDB 2.0.1+ extension repository for hosting and distributing extensions.

## Prerequisites

- A domain name (or IP address for testing)
- HTTPS support (required by DuckDB)
- OpenSSL for key generation
- Bash shell
- Access to sign your extensions (private key)

## Step 1: Generate Cryptographic Keys

DuckDB extensions must be cryptographically signed. Generate an RSA key pair:

```bash
# Generate a private key (keep this secret!)
openssl genrsa -out duckdb_private_key.pem 4096

# Extract the public key (this goes in .well-known/duckdb-extension-repo.json)
openssl rsa -in duckdb_private_key.pem -pubout -out duckdb_public_key.pem

# Store the private key securely
mv duckdb_private_key.pem ~/.ssh/
chmod 600 ~/.ssh/duckdb_private_key.pem
```

## Step 2: Configure the Repository Metadata

Update `.well-known/duckdb-extension-repo.json`:

```json
{
  "version": 1,
  "repository_url": "https://your-domain.com",
  "signature_keys": [
    "-----BEGIN PUBLIC KEY-----\nMIIBIjANBgkqhkiG9w0B...\n-----END PUBLIC KEY-----"
  ]
}
```

Replace:
- `your-domain.com` with your actual domain
- The key in `signature_keys` with your public key (the full content of `duckdb_public_key.pem`)
- `version` is required and must be set to 1
- `signature_keys` is an array and can contain multiple keys

## Step 3: Set Up Directory Structure

Create version and platform directories for DuckDB 2.0.1:

```bash
# DuckDB 2.0.1+ directory structure
mkdir -p v2.0.1/{osx_arm64,osx_amd64,linux_amd64,linux_aarch64,windows_amd64,wasm_eh,wasm_mvp}

# For additional versions you want to support
mkdir -p v2.0.2/{osx_arm64,osx_amd64,linux_amd64,linux_aarch64,windows_amd64}
```

**Start with DuckDB 2.0.1**. Add additional version directories only if you need to support multiple versions.

## Step 4: Sign and Place Your Extensions

Use the provided script to sign extensions:

```bash
./scripts/sign-extension.sh \
  /path/to/extension.duckdb_extension \
  v2.0.1 \
  osx_arm64 \
  ~/.ssh/duckdb_private_key.pem
```

This will:
1. Sign the extension with your private key
2. Compress it with gzip
3. Place it in the correct directory: `v2.0.1/osx_arm64/extension.duckdb_extension.gz`

## Step 5: Deploy to Your Domain

Deploy this repository to your web server with HTTPS support:

```bash
# Example using rsync
rsync -avz . user@your-domain.com:/var/www/duckdb-extensions/

# Example using git
git clone <your-repo> /var/www/duckdb-extensions/
```

**Important Files:**
- `.nojekyll` — If using GitHub Pages, this enables the `.well-known` directory to be served correctly
- `index.html` — Landing page for users accessing the repository in a browser
- `.well-known/duckdb-extension-repo.json` — Repository metadata (required)

Ensure:
- HTTPS is enabled (self-signed certs work for testing)
- `.well-known` directory is accessible
- `.nojekyll` file is preserved (if using GitHub Pages)
- Extensions directory is readable

## Step 6: Verify Setup

Test that your repository is correctly configured:

```bash
# Check the metadata file is accessible
curl -v https://your-domain.com/.well-known/duckdb-extension-repo.json

# Check an extension file exists
curl -I https://your-domain.com/v2.0.1/osx_arm64/my_extension.duckdb_extension.gz
```

## Step 7: Register with DuckDB 2.0.1+

Users can now register your repository with **DuckDB 2.0.1 or later**:

```sql
-- By domain name (simplest - DuckDB 2.0.1+)
SET custom_extension_repository = 'your-domain.com';

-- Or by full URL
SET custom_extension_repository = 'https://your-domain.com';
```

Then install extensions:

```sql
INSTALL my_extension;
LOAD my_extension;
```

**Note**: This template targets **DuckDB 2.0.1+**. The `.well-known/duckdb-extension-repo.json` metadata file format used here is specific to DuckDB 2.0.1 and later.

## Configuration Options in DuckDB 2.0.1+

The `allow_extension_repositories` setting controls which repositories can be used:

```sql
-- Allow all repositories (default)
SET allow_extension_repositories = 'all';

-- Allow only specific hosts
SET allow_extension_repositories = 'hosts_only';
SET custom_user_agent = 'your-domain.com';

-- Explicitly allow a repository
SET custom_extension_repository = 'your-domain.com';
```

## Supported Platforms

Build and sign extensions for the platforms you support:

| Platform | Description |
|----------|-------------|
| `osx_arm64` | macOS (Apple Silicon, M1/M2/M3) |
| `osx_amd64` | macOS (Intel) |
| `linux_amd64` | Linux (x86_64) |
| `linux_aarch64` | Linux (ARM 64-bit) |
| `windows_amd64` | Windows (x86_64) |
| `wasm_eh` | WebAssembly (with exception handling) |
| `wasm_mvp` | WebAssembly (minimal viable product) |

## Best Practices

1. **Keep your private key secure**: Never commit it to git
2. **Use separate keys per repository**: Consider different repositories for different extension sets
3. **Version your extensions**: Use semantic versioning for extension versions
4. **Test before production**: Test with DuckDB in development before publicizing your repository
5. **Monitor downloads**: Track which extensions and platforms are being used
6. **Document your extensions**: Include README files for each extension's features and usage

## Troubleshooting

### "Repository not found"
- Verify HTTPS is enabled
- Check that `.well-known/duckdb-extension-repo.json` is accessible
- Ensure the domain name is correct

### "Invalid signature"
- Verify the public key in `.well-known/duckdb-extension-repo.json` matches your private key
- Re-sign extensions with the correct key
- Check that the signing script didn't encounter errors

### "Platform not available"
- Verify the extension file exists in the correct platform directory
- Check that the directory structure matches: `v{version}/{platform}/{name}.duckdb_extension.gz`
- Ensure the file is properly gzipped

### "Extension fails to load"
- Check extension compatibility with the DuckDB version
- Review extension build logs for errors
- Test locally before uploading to the repository

## Next Steps

- Review [SIGNING.md](SIGNING.md) for detailed cryptographic signing information
- Build your first extension using the [DuckDB extension template](https://github.com/duckdb/extension-template)
- Add multiple platforms and versions to support diverse users
- Consider automating the build and signing process in CI/CD

## Resources

- [DuckDB Extension Overview](https://duckdb.org/docs/extensions/overview.html)
- [DuckDB Extension Development](https://github.com/duckdb/extension-template)
- [DuckDB 2.0.1 Release Notes](https://duckdb.org/2026/11/20/announcing-duckdb-201)
