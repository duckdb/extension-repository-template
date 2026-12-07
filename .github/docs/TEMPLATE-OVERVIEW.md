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
.
├── .nojekyll                          # GitHub Pages: serve dot-directories (.well-known) as they are
├── index.html                         # Landing page for browsers
├── LICENSE
├── .well-known/
│   └── duckdb-extension-repo.json    # Repository metadata and public key: what DuckDB reads
├── .host/
│   └── duckdb-extension-repo.json    # Pointer for a domain to serve at /.well-known/, enabling the host form
├── {VERSION_DIR}/                     # DuckDB version (v2.0.1) or, for a dev build, its source id (c323c78907)
│   └── {PLATFORM}/                    # e.g. osx_arm64, as in the extension's footer
│       ├── {EXTENSION_NAME}.duckdb_extension.gz     # native platforms, gzipped
│       └── {EXTENSION_NAME}.duckdb_extension.wasm   # wasm_* platforms, uncompressed
└── .github/                           # everything that is not served content
    ├── README.md                      # This file (GitHub shows it as the repository README)
    ├── CONTRIBUTING.md
    ├── CHANGELOG.md
    ├── scripts/
    │   ├── setup-key.sh               # Generate or take the key; write .well-known, index.html; set the secret
    │   └── sign-extension.sh          # Sign (or re-sign) an extension and place it
    ├── workflows/
    │   ├── publish.yml                # The only place the key is used: takes a run's artifacts, re-signs, places, commits
    │   ├── gather.yml                 # Read-only: fetches extensions from another repository into artifacts
    │   ├── mirror.yml                 # gather then publish, in one run
    │   └── test.yml                   # Checks what is published: CREATE EXTENSION REPOSITORY, INSTALL, LOAD per platform
    └── docs/
        ├── HOW-IT-WORKS.md            # What is served, how DuckDB finds and trusts it, each workflow
        ├── SETUP.md                   # Setup, publishing and deployment guide
        ├── USAGE.md                   # How users install extensions
        ├── SIGNING.md                 # Signing and security guide
        ├── TEMPLATE-OVERVIEW.md
        └── VERIFICATION.md
```

## Key Files

### `.well-known/duckdb-extension-repo.json`
Metadata file that enables DuckDB to discover your repository by domain name. Contains:
- Repository URL
- Public RSA key for signature verification

**Example:**
```json
{
  "version": 1,
  "repository_url": "https://your-domain.com/your-repo",
  "signature_keys": ["-----BEGIN PUBLIC KEY-----\n...\n-----END PUBLIC KEY-----"]
}
```

### `.github/scripts/sign-extension.sh`
Signs an extension the way DuckDB verifies it:
1. Hashes the file (SHA-256 of each 1 MiB segment, then SHA-256 of the digests)
2. Signs the hash with your RSA-2048 key and appends the 256-byte signature to the file
3. Verifies the result
4. Gzips it (native) or leaves it uncompressed (`.wasm`) and places it under `<version dir>/<platform>/`

`RESIGN=1` replaces the signature of an already signed build.

**Usage:**
```bash
.github/scripts/sign-extension.sh ~/keys/duckdb_private_key.pem build/my_extension.duckdb_extension v2.0.1 osx_arm64
```

### Documentation

| File | Purpose |
|------|---------|
| `../README.md` | Quick start and overview |
| `HOW-IT-WORKS.md` | What is served, how DuckDB finds and trusts it, each workflow |
| `SETUP.md` | Step-by-step setup, publishing and deployment |
| `USAGE.md` | How users install extensions |
| `SIGNING.md` | Cryptographic signing and security |
| `../CONTRIBUTING.md` | Guidelines for contributors |
| `../CHANGELOG.md` | Version history and changes |

### CI/CD

`.github/workflows/publish.yml` publishes builds made in other repositories' CI. A producer sends a
`repository_dispatch` naming its run (a token able to do that is the authorization); the workflow downloads the run's
artifacts, reads each extension's version and platform from its footer, re-signs with
the `EXTENSION_REPO_SIGNING_KEY` secret, places and commits to `main` for GitHub Pages.

`.github/workflows/gather.yml` (read-only, no secrets) fetches named extensions for every platform from another
repository (`https://extensions.duckdb.org`, `v2.0.1`, `httpfs`) into artifacts. `.github/workflows/mirror.yml`
runs gather and then publish in one run: the way to bootstrap a repository or test the whole chain before you have
extensions of your own.

## Getting Started (5 Steps)

### 1. Generate Signing Keys
```bash
openssl genrsa -out ~/keys/duckdb_private_key.pem 2048   # must be 2048: DuckDB accepts no other size
openssl rsa -in ~/keys/duckdb_private_key.pem -pubout > ~/keys/duckdb_public_key.pem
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

### 3. Sign Your Extension
The script creates the version and platform directories:
```bash
.github/scripts/sign-extension.sh ~/keys/duckdb_private_key.pem my_extension.duckdb_extension v2.0.1 osx_arm64
```

### 4. Or Let CI Publish
Store the private key as the `EXTENSION_REPO_SIGNING_KEY` secret and have the producing repository's CI send a
`repository_dispatch` after each successful build. See `SETUP.md`.

### 5. Deploy
Enable GitHub Pages on `main`, or upload the tree to any HTTPS server:
```bash
rsync -avz --exclude .git . user@your-domain.com:/var/www/extensions/
```

## Platforms Supported

| Platform | Description | Directory |
|----------|-------------|-----------|
| osx_arm64 | macOS (Apple Silicon) | v{VERSION}/osx_arm64 |
| osx_amd64 | macOS (Intel) | v{VERSION}/osx_amd64 |
| linux_amd64 | Linux (x86_64, glibc) | v{VERSION}/linux_amd64 |
| linux_arm64 | Linux (ARM 64-bit, glibc) | v{VERSION}/linux_arm64 |
| linux_amd64_musl | Linux (x86_64, musl, e.g. Alpine) | v{VERSION}/linux_amd64_musl |
| linux_arm64_musl | Linux (ARM 64-bit, musl) | v{VERSION}/linux_arm64_musl |
| windows_amd64 | Windows (x86_64) | v{VERSION}/windows_amd64 |
| windows_arm64 | Windows (ARM 64-bit) | v{VERSION}/windows_arm64 |
| windows_amd64_mingw | Windows (x86_64, MinGW, used by the R package) | v{VERSION}/windows_amd64_mingw |
| wasm_mvp | WebAssembly (MVP), older DuckDB versions | v{VERSION}/wasm_mvp |
| wasm_eh | WebAssembly (exception handling) | v{VERSION}/wasm_eh |
| wasm_threads | WebAssembly (exception handling and threads) | v{VERSION}/wasm_threads |

## Extension File Naming

Extensions are stored as:
```
{VERSION_DIR}/{PLATFORM}/{EXTENSION_NAME}.duckdb_extension.gz     # native platforms
{VERSION_DIR}/{PLATFORM}/{EXTENSION_NAME}.duckdb_extension.wasm   # wasm platforms, uncompressed
```

`{VERSION_DIR}` is the DuckDB version (`v2.0.1`) or, for a development build, its source id (`c323c78907`). The
signature is inside the file; there are no sidecar files.

**Example files:**
```
v2.0.1/osx_arm64/my_extension.duckdb_extension.gz
v2.0.1/linux_amd64/my_extension.duckdb_extension.gz
v2.0.1/wasm_eh/my_extension.duckdb_extension.wasm
```

## Usage in DuckDB

Once deployed, users can register and use your repository:

```sql
-- Create the repository by host (DuckDB 2.0.1+, allowed by default)
CREATE EXTENSION REPOSITORY your-domain.com;

-- Or by prefix, e.g. a GitHub Pages project site (needs the opt-in)
SET allow_extension_repositories = 'allowed';
CREATE EXTENSION REPOSITORY myrepo WITH PREFIX 'https://<user>.github.io/<repo>';

-- Install and load from it
INSTALL my_extension FROM your-domain.com;
LOAD my_extension FROM your-domain.com;

-- Use the extension
SELECT my_extension_function();
```

## Security Features

✅ **RSA Cryptographic Signing** - All extensions are signed with private keys  
✅ **Signature Verification** - DuckDB verifies signatures on load  
✅ **Private Key Protection** - `.gitignore` prevents accidental commits  
✅ **HTTPS Only** - Required for repository access  
✅ **Key Pinning** - users pin the keys at `CREATE EXTENSION REPOSITORY`; rotation is documented  
✅ **Key Stays Home** - producers' CI never sees the signing key; they hold a revocable dispatch token  

See `SIGNING.md` for detailed security information.

## Customization

This is a template—customize it for your needs:

- **Domain**: Update `.well-known/duckdb-extension-repo.json`
- **Versions**: Add/remove version directories as needed
- **Platforms**: Include only platforms you support
- **CI/CD**: customize `.github/workflows/publish.yml` if needed
- **Documentation**: Update README and guides
- **License**: Update LICENSE file

## Related Resources

- **Building Extensions**: [DuckDB Extension Template](https://github.com/duckdb/extension-template)
- **Extension Docs**: [DuckDB Extensions Overview](https://duckdb.org/docs/extensions/overview.html)
- **DuckDB 2.0.1**: [Release Announcement](https://duckdb.org/2026/11/20/announcing-duckdb-201)
- **Example Repository**: [carlopi's Extension Repository](https://carlopi.github.io/example-duckdb-extension-repository/)

## Next Steps

1. **Read [SETUP.md](SETUP.md)** - Detailed setup instructions
2. **Review [SIGNING.md](SIGNING.md)** - Understand security model
3. **Configure your domain** - Update `.well-known/duckdb-extension-repo.json`
4. **Build your first extension** - Use DuckDB extension template
5. **Sign and publish** - Use `.github/scripts/sign-extension.sh`
6. **Deploy** - Upload to your HTTPS domain
7. **Test** - Verify installation works in DuckDB

## Questions?

- **Setup help**: See `SETUP.md`
- **Security questions**: See `SIGNING.md`
- **DuckDB extensions**: See [DuckDB documentation](https://duckdb.org/docs/extensions/overview.html)
- **Contributing**: See `../CONTRIBUTING.md`

## License

MIT License - See `LICENSE` at the repository root.

---

**Ready to get started?** Begin with [docs/SETUP.md](SETUP.md).
