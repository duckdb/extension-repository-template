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
├── .well-known/
│   └── duckdb-extension-repo.json        # Repository configuration
├── v{VERSION}/
│   └── {PLATFORM}/
│       └── {EXTENSION}.duckdb_extension.gz    # Signed extensions
├── docs/
│   ├── SETUP.md                          # Setup instructions
│   ├── SIGNING.md                        # Security and signing guide
│   └── CONTRIBUTING.md                   # This file
├── scripts/
│   └── sign-extension.sh                 # Signing script
└── .github/
    └── workflows/
        └── publish-extension.yml         # CI/CD template
```

## Supported Platforms

Build extensions for one or more of these platforms:

- `osx_arm64` - macOS (Apple Silicon)
- `osx_amd64` - macOS (Intel)
- `linux_amd64` - Linux (x86_64)
- `linux_aarch64` - Linux (ARM)
- `windows_amd64` - Windows (x86_64)
- `wasm_eh` - WebAssembly (with exception handling)
- `wasm_mvp` - WebAssembly (MVP)

## Signing Process

Extensions must be signed with the repository's private key. Use the provided script:

```bash
./scripts/sign-extension.sh \
  /path/to/extension.duckdb_extension \
  v2.0.1 \
  osx_arm64 \
  ~/.ssh/duckdb_private_key.pem
```

See [docs/SIGNING.md](docs/SIGNING.md) for detailed information.

## Security

- **Never commit private keys** to git
- **Keep signing keys secure** using environment variables or secret management systems
- **Use HTTPS** for all repository deployments
- **Verify signatures** before distributing extensions
- **Rotate keys periodically** for security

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
# Create directories for an additional DuckDB 2.0.x version
mkdir -p v2.0.2/{osx_arm64,osx_amd64,linux_amd64,linux_aarch64,windows_amd64}

# Sign and place extensions for the new version
./scripts/sign-extension.sh \
  build/my_extension.duckdb_extension \
  v2.0.2 \
  osx_arm64 \
  ~/.ssh/duckdb_private_key.pem
```

**Note**: Only add versions for DuckDB 2.0.1 or later.

### Testing Your Repository

```sql
-- Set the custom repository
SET custom_extension_repository = 'your-domain.com';

-- List available extensions
SELECT * FROM duckdb_extensions();

-- Install an extension
INSTALL my_extension;

-- Load the extension
LOAD my_extension;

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
