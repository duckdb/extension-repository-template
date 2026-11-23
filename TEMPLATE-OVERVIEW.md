# DuckDB Extension Repository Template - Overview

This document provides a quick overview of the template structure and what each component does.

## What This Template Is

This is a **reusable template for creating a DuckDB 2.0.1+ Extension Repository Server**—a domain that hosts and distributes pre-compiled, cryptographically signed DuckDB extensions for DuckDB 2.0.1 and later.

**Not** a template for building extensions themselves (see [DuckDB extension-template](https://github.com/duckdb/extension-template) for that).

## Why Use This Template

✅ **DuckDB 2.0.1+ standard** - Built for the latest DuckDB version  
✅ **Simplified setup** - Start with a production-ready structure  
✅ **Security-first** - Built-in cryptographic signing  
✅ **Domain name registration** - Simplified repository discovery supported in DuckDB 2.0.1+  
✅ **Well-documented** - Comprehensive guides and examples  
✅ **CI/CD ready** - GitHub Actions workflow template included  

## Directory Structure

```
extension-repository-template/
├── .well-known/
│   └── duckdb-extension-repo.json        # Repository metadata and public key (DuckDB 2.0.1+)
├── v2.0.1/                              # DuckDB 2.0.1+ version directories
│   ├── osx_arm64/                       # Platform-specific extensions
│   ├── osx_amd64/
│   ├── linux_amd64/
│   ├── linux_aarch64/
│   ├── windows_amd64/
│   ├── wasm_eh/
│   └── wasm_mvp/
├── docs/
│   ├── SETUP.md                         # Configuration and deployment guide
│   ├── SIGNING.md                       # Security and signing documentation
│   └── CONTRIBUTING.md                  # Contribution guidelines
├── scripts/
│   └── sign-extension.sh                # Automated signing script
├── .github/workflows/
│   └── publish-extension.yml            # CI/CD template
├── README.md                            # Quick start guide
├── CHANGELOG.md                         # Version history
├── LICENSE                              # MIT license template
├── .gitignore                           # Safe defaults for git
├── .editorconfig                        # Consistent formatting
└── TEMPLATE-OVERVIEW.md                 # This file
```

## Key Files

### `.well-known/duckdb-extension-repo.json`
Metadata file that enables DuckDB to discover your repository by domain name. Contains:
- Repository URL
- Public RSA key for signature verification

**Example:**
```json
{
  "url": "https://your-domain.com",
  "signing_key": "-----BEGIN PUBLIC KEY-----\n...\n-----END PUBLIC KEY-----"
}
```

### `scripts/sign-extension.sh`
Automated script that:
1. Compresses extensions with gzip
2. Signs them with your private RSA key
3. Verifies the signature
4. Places files in the correct directory structure

**Usage:**
```bash
./scripts/sign-extension.sh \
  build/my_extension.duckdb_extension \
  v2.0.1 \
  osx_arm64 \
  ~/.ssh/duckdb_private_key.pem
```

### Documentation

| File | Purpose |
|------|---------|
| `README.md` | Quick start and overview |
| `docs/SETUP.md` | Step-by-step setup instructions |
| `docs/SIGNING.md` | Cryptographic signing and security |
| `CONTRIBUTING.md` | Guidelines for contributors |
| `CHANGELOG.md` | Version history and changes |

### CI/CD

`.github/workflows/publish-extension.yml` is a template for automating:
- Building extensions
- Signing with private keys
- Publishing to your domain
- Verifying integrity

## Getting Started (5 Steps)

### 1. Generate Signing Keys
```bash
openssl genrsa -out ~/.ssh/duckdb_private_key.pem 4096
openssl rsa -in ~/.ssh/duckdb_private_key.pem -pubout > ~/.ssh/duckdb_public_key.pem
```

### 2. Configure Repository
Edit `.well-known/duckdb-extension-repo.json`:
```json
{
  "version": 1,
  "repository_url": "https://your-domain.com",
  "signature_keys": [
    "...[your public key]..."
  ]
}
```

### 3. Create Directory Structure
Version and platform directories are pre-created. Add more as needed:
```bash
mkdir -p v2.0.2/{osx_arm64,linux_amd64,windows_amd64}
```

### 4. Sign Your Extension
```bash
./scripts/sign-extension.sh \
  my_extension.duckdb_extension \
  v2.0.1 \
  osx_arm64 \
  ~/.ssh/duckdb_private_key.pem
```

### 5. Deploy to Domain
Upload to your HTTPS-enabled server:
```bash
rsync -avz . user@your-domain.com:/var/www/extensions/
```

## Platforms Supported

| Platform | Description | Directory |
|----------|-------------|-----------|
| osx_arm64 | macOS (Apple Silicon) | v{VERSION}/osx_arm64 |
| osx_amd64 | macOS (Intel) | v{VERSION}/osx_amd64 |
| linux_amd64 | Linux (x86_64) | v{VERSION}/linux_amd64 |
| linux_aarch64 | Linux (ARM 64-bit) | v{VERSION}/linux_aarch64 |
| windows_amd64 | Windows (x86_64) | v{VERSION}/windows_amd64 |
| wasm_eh | WebAssembly (exception handling) | v{VERSION}/wasm_eh |
| wasm_mvp | WebAssembly (MVP) | v{VERSION}/wasm_mvp |

## Extension File Naming

Extensions are stored as:
```
v{DUCKDB_VERSION}/{PLATFORM}/{EXTENSION_NAME}.duckdb_extension.gz
```

**Example files:**
```
v2.0.1/osx_arm64/json_extension.duckdb_extension.gz
v2.0.1/osx_arm64/json_extension.duckdb_extension.gz.sig
v2.0.1/linux_amd64/json_extension.duckdb_extension.gz
v2.0.1/linux_amd64/json_extension.duckdb_extension.gz.sig
```

## Usage in DuckDB

Once deployed, users can register and use your repository:

```sql
-- Register the repository (DuckDB 2.0.1+)
SET custom_extension_repository = 'your-domain.com';

-- Or with full URL
SET custom_extension_repository = 'https://your-domain.com';

-- List available extensions
SELECT * FROM duckdb_extensions();

-- Install an extension
INSTALL my_extension;

-- Load the extension
LOAD my_extension;

-- Use the extension
SELECT my_extension_function();
```

## Security Features

✅ **RSA Cryptographic Signing** - All extensions are signed with private keys  
✅ **Signature Verification** - DuckDB verifies signatures on load  
✅ **Private Key Protection** - `.gitignore` prevents accidental commits  
✅ **HTTPS Only** - Required for repository access  
✅ **Key Rotation Support** - Update keys periodically  
✅ **CI/CD Secret Management** - Template includes secure key handling  

See `docs/SIGNING.md` for detailed security information.

## Customization

This is a template—customize it for your needs:

- **Domain**: Update `.well-known/duckdb-extension-repo.json`
- **Versions**: Add/remove version directories as needed
- **Platforms**: Include only platforms you support
- **CI/CD**: Customize `.github/workflows/publish-extension.yml`
- **Documentation**: Update README and guides
- **License**: Update LICENSE file

## Related Resources

- **Building Extensions**: [DuckDB Extension Template](https://github.com/duckdb/extension-template)
- **Extension Docs**: [DuckDB Extensions Overview](https://duckdb.org/docs/extensions/overview.html)
- **DuckDB 2.0.1**: [Release Announcement](https://duckdb.org/2026/11/20/announcing-duckdb-201)
- **Example Repository**: [carlopi's Extension Repository](https://carlopi.github.io/example-duckdb-extension-repository/)

## Next Steps

1. **Read [SETUP.md](docs/SETUP.md)** - Detailed setup instructions
2. **Review [SIGNING.md](docs/SIGNING.md)** - Understand security model
3. **Configure your domain** - Update `.well-known/duckdb-extension-repo.json`
4. **Build your first extension** - Use DuckDB extension template
5. **Sign and publish** - Use `scripts/sign-extension.sh`
6. **Deploy** - Upload to your HTTPS domain
7. **Test** - Verify installation works in DuckDB

## Questions?

- **Setup help**: See `docs/SETUP.md`
- **Security questions**: See `docs/SIGNING.md`
- **DuckDB extensions**: See [DuckDB documentation](https://duckdb.org/docs/extensions/overview.html)
- **Contributing**: See `CONTRIBUTING.md`

## License

MIT License - See LICENSE for details.

---

**Ready to get started?** Begin with [docs/SETUP.md](docs/SETUP.md).
