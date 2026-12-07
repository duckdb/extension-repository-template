# Contributing to This Extension Repository

This template repository is designed to be forked and customized for your own extension distribution needs.

## Using This Template

### For Repository Maintainers

1. **Fork or clone this template** as the basis for your extension repository
2. **Customize the configuration**:
   - Update `.well-known/duckdb-extension-repo.json` with your domain and public key
   - Update `README.md` with your repository information
   - Update `LICENSE` with your name/organization
3. **Set up signing keys** (see [docs/SETUP.md](docs/SETUP.md))
4. **Add your extensions** using the provided signing script
5. **Deploy** to your domain with HTTPS support

### For Extension Contributors

If you're contributing extensions to someone else's repository:

1. **Build your extension** using the [DuckDB extension template](https://github.com/duckdb/extension-template)
2. **Provide the compiled binaries** for the platforms you support
3. **Request inclusion** via the repository's contribution process
4. **Wait for review and signing** by the repository maintainers

Repository maintainers will:
- Review your extension for security and compatibility
- Sign it with their private key
- Place it in the correct directory structure
- Test it before publication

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

## Supported Platforms

Build extensions for one or more of these platforms:

- `osx_arm64` - macOS (Apple Silicon)
- `osx_amd64` - macOS (Intel)
- `linux_amd64` - Linux (x86_64, glibc)
- `linux_arm64` - Linux (ARM 64-bit, glibc)
- `linux_amd64_musl` - Linux (x86_64, musl, e.g. Alpine)
- `linux_arm64_musl` - Linux (ARM 64-bit, musl)
- `windows_amd64` - Windows (x86_64)
- `windows_arm64` - Windows (ARM 64-bit)
- `windows_amd64_mingw` - Windows (x86_64, MinGW, used by the R package)
- `wasm_mvp` - WebAssembly (MVP), older DuckDB versions
- `wasm_eh` - WebAssembly (exception handling)
- `wasm_threads` - WebAssembly (exception handling and threads)

## Signing Process

Extensions must be signed with the repository's private key. Use the provided script:

```bash
.github/scripts/sign-extension.sh ~/keys/duckdb_private_key.pem /path/to/extension.duckdb_extension v2.0.1 osx_arm64
```

Or let the producer's CI publish through `.github/workflows/publish.yml`: the producer gets a token that can
dispatch to this repository, and the key never leaves it. See [docs/SIGNING.md](docs/SIGNING.md) and
[docs/SETUP.md](docs/SETUP.md).

## Security

- **Never commit private keys** to git
- **Keep signing keys secure** using environment variables or secret management systems
- **Use HTTPS** for all repository deployments
- **Use an RSA-2048 key**: DuckDB accepts no other size
- **Remember keys are pinned**: users who created the repository keep the keys they saw; rotation means they re-create it

See [docs/SIGNING.md](docs/SIGNING.md) for security best practices.

## Extension Compatibility with DuckDB 2.0.1+

This template targets **DuckDB 2.0.1 and later**. Ensure extensions are compatible:

- Build extensions for **DuckDB 2.0.1+** using the [DuckDB extension template](https://github.com/duckdb/extension-template)
- Test with **DuckDB 2.0.1** as the minimum version
- Document any version requirements in extension metadata
- Consider supporting multiple DuckDB 2.0.x versions if possible
- Do not use this template for DuckDB versions before 2.0.1

## Repository Maintenance

### Adding Support for Additional DuckDB Versions

This template starts with **DuckDB 2.0.1**. To support additional versions:

```bash
# Sign and place a build made against DuckDB 2.0.2; the script creates v2.0.2/osx_arm64/
.github/scripts/sign-extension.sh ~/keys/duckdb_private_key.pem build/my_extension.duckdb_extension v2.0.2 osx_arm64
```

The publish workflow reads the version from each extension's footer, so new versions need no configuration.

**Note**: Only add versions for DuckDB 2.0.1 or later.

### Testing Your Repository

```sql
-- Create the repository (by host; or WITH PREFIX '<url>' after SET allow_extension_repositories = 'allowed')
CREATE EXTENSION REPOSITORY your-domain.com;

-- Install and load an extension from it
INSTALL my_extension FROM your-domain.com;
LOAD my_extension FROM your-domain.com;

-- See what is installed and from where
SELECT extension_name, installed, loaded, repository FROM duckdb_extensions() WHERE extension_name = 'my_extension';

-- Use the extension
SELECT my_extension_function();
```

### Monitoring Downloads

Consider implementing download logging or analytics to understand:
- Which extensions are most popular
- Which platforms users are on
- Usage patterns over time

## Best Practices

1. **Document your extensions**: Include README or help text
2. **Version semantically**: Use semantic versioning for extension releases
3. **Support multiple platforms**: Cover common platforms when possible
4. **Test thoroughly**: Test with different DuckDB versions
5. **Keep key secure**: Use CI/CD secrets for signing keys
6. **Monitor performance**: Ensure your domain can handle traffic
7. **Provide support**: Document how users can report issues

## Resources

- [DuckDB Extension Overview](https://duckdb.org/docs/extensions/overview.html)
- [DuckDB Extension Template](https://github.com/duckdb/extension-template)
- [DuckDB 2.0.1 Release Notes](https://duckdb.org/2026/11/20/announcing-duckdb-201)
- [Example Extension Repository](https://carlopi.github.io/example-duckdb-extension-repository/)

## Support

For questions about:
- **This template**: Check the docs/ directory or README.md
- **DuckDB extensions**: See [DuckDB documentation](https://duckdb.org/docs/extensions/overview.html)
- **Extension development**: See [DuckDB extension template](https://github.com/duckdb/extension-template)

## License

This template is provided under the MIT License. See LICENSE for details.
