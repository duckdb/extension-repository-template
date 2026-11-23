# DuckDB Extension Repository Template

A reusable template for hosting and distributing DuckDB extensions for **DuckDB 2.0.1 and later**. This repository serves as a template for creating your own DuckDB extension repository that can be registered and used by DuckDB clients.

## Overview

This template implements the DuckDB 2.0.1+ extension repository standard, allowing you to:
- Host signed DuckDB extensions (DuckDB 2.0.1+)
- Register your repository with custom domain names (simplified discovery in DuckDB 2.0.1+)
- Manage multiple versions and platforms
- Maintain cryptographic integrity of your extensions

## Repository Structure

```
.
├── .nojekyll                          # GitHub Pages: enables .well-known serving
├── index.html                         # Landing page for browsers
├── .well-known/
│   └── duckdb-extension-repo.json    # Repository metadata and public key
├── v{VERSION}/                        # Version directories (e.g., v2.0.1)
│   └── {PLATFORM}/                    # Platform directories (e.g., osx_arm64)
│       └── {EXTENSION_NAME}.duckdb_extension.gz
├── scripts/
│   └── sign-extension.sh              # Script to sign and place extensions
├── docs/
│   ├── SETUP.md                       # Setup and deployment guide
│   ├── USAGE.md                       # How users install extensions
│   └── SIGNING.md                     # Signing and security guide
└── README.md                          # This file
```

## Supported Platforms

Extensions are organized by platform:
- `osx_arm64` - macOS (Apple Silicon)
- `osx_amd64` - macOS (Intel)
- `linux_amd64` - Linux (x86_64)
- `linux_aarch64` - Linux (ARM)
- `windows_amd64` - Windows (x86_64)
- `wasm_eh` - WebAssembly (with exception handling)
- `wasm_mvp` - WebAssembly (MVP)

## Quick Start

1. **Clone this template**
   ```bash
   git clone <this-repo> your-extension-repo
   cd your-extension-repo
   ```

2. **Configure your repository**
   - Update `.well-known/duckdb-extension-repo.json` with your domain and public key
   - See [SETUP.md](docs/SETUP.md) for detailed instructions

3. **Sign and add extensions**
   ```bash
   ./scripts/sign-extension.sh <extension-file> <version> <platform> <private-key>
   ```

4. **Host on your domain**
   - Deploy this repository to your web server
   - Ensure HTTPS is enabled
   - The `.well-known` file will be automatically discovered

5. **Register with DuckDB 2.0.1+**
   ```sql
   -- Users can register your repository by domain name (DuckDB 2.0.1+)
   SET custom_extension_repository = 'your-domain.com';
   ```

## Repository Discovery

DuckDB can discover your extension repository in multiple ways:

1. **By domain name** (DuckDB 2.0.1+):
   ```sql
   SET custom_extension_repository = 'your-domain.com';
   ```
   DuckDB automatically looks for `https://your-domain.com/.well-known/duckdb-extension-repo.json`

2. **By full URL**:
   ```sql
   SET custom_extension_repository = 'https://your-domain.com';
   ```

3. **By configuration file** (older DuckDB versions):
   Include the repository URL and signing key in DuckDB configuration

## Security

Extensions are cryptographically signed to ensure integrity. See [SIGNING.md](docs/SIGNING.md) for:
- Key generation
- Signing process
- Verification details

## Example: Adding an Extension

```bash
# Sign and place the extension
./scripts/sign-extension.sh \
  ./my_extension.duckdb_extension \
  v2.0.1 \
  osx_arm64 \
  ~/.ssh/duckdb_private_key

# Result: v2.0.1/osx_arm64/my_extension.duckdb_extension.gz
```

## How Users Install Extensions from Your Repository

Once deployed, users (DuckDB 2.0.1+) can install extensions using two methods.

**For comprehensive usage guide, see [docs/USAGE.md](docs/USAGE.md).**

### Quick Overview

### Method 1: By Domain Name (Simplest)

```sql
-- Create the repository using just your domain
CREATE EXTENSION REPOSITORY your-domain.com;

-- Install an extension
INSTALL inet FROM your-domain.com;

-- Load the extension
LOAD inet FROM your-domain.com;

-- Use it
SELECT * FROM inet_aton('127.0.0.1');
```

### Method 2: By URL

```sql
-- Create the repository with explicit URL
CREATE EXTENSION REPOSITORY myrepo WITH PREFIX 'https://your-domain.com';

-- Install and load
INSTALL inet FROM myrepo;
LOAD inet FROM myrepo;
```

### Security Verification

When users create the repository, DuckDB displays the public key fingerprint:

```sql
CREATE EXTENSION REPOSITORY your-domain.com;
-- Output: Public key fingerprint: sha256:abc123def456...
```

Users should verify this matches your official key (publish it on your website or documentation).

### Useful Commands

```sql
-- List all extensions in your repository
SELECT * FROM duckdb_extensions() WHERE repository = 'your-domain.com';

-- Check which repositories are registered
SELECT * FROM duckdb_extension_repositories();

-- Get extension details
SELECT * FROM duckdb_extensions() WHERE extension_name = 'inet';
```

## Testing Your Repository

1. Host this directory on your domain with HTTPS
2. Verify the `.well-known` file is accessible:
   ```bash
   curl https://your-domain.com/.well-known/duckdb-extension-repo.json
   ```
3. Install an extension in DuckDB:
   ```sql
   SET custom_extension_repository = 'your-domain.com';
   INSTALL my_extension;
   LOAD my_extension;
   ```

## Resources

- [DuckDB Extension Documentation](https://duckdb.org/docs/extensions/overview.html)
- [Extension Development Guide](https://github.com/duckdb/extension-template)
- [Example Extension Repository](https://carlopi.github.io/example-duckdb-extension-repository/)
- [DuckDB 2.0.1 Announcement](https://duckdb.org/2026/11/20/announcing-duckdb-201)

## License

This template is provided as-is. Extensions added to this repository should include their own license files.

## Contributing

This is a template repository. To use it:
1. Click "Use this template" on GitHub or clone it
2. Customize for your domain and extensions
3. Add your signed extensions following the directory structure

For questions about DuckDB extensions, refer to the official [DuckDB documentation](https://duckdb.org/docs/).
