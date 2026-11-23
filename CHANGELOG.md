# Changelog

All notable changes to this DuckDB Extension Repository Template will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-11-23

### Added

- Initial repository template for DuckDB extension distribution
- `.well-known/duckdb-extension-repo.json` configuration file
- Directory structure for versioned and platform-specific extensions
- `scripts/sign-extension.sh` for signing extensions with RSA keys
- Comprehensive documentation:
  - `docs/SETUP.md` - Setup and configuration guide
  - `docs/SIGNING.md` - Security and signing documentation
  - `README.md` - Quick start and overview
- Example GitHub Actions workflow for automated signing and publishing
- `.editorconfig` for consistent code formatting
- `.gitignore` with sensible defaults for private keys and build artifacts
- `CONTRIBUTING.md` for contributor guidelines
- `LICENSE` (MIT) template
- Support for all DuckDB 2.0.1+ standard platforms:
  - macOS (Apple Silicon and Intel)
  - Linux (x86_64 and ARM)
  - Windows (x86_64)
  - WebAssembly (with exception handling and MVP variants)

### Features

- Cryptographic signing of extensions using RSA keys
- Automatic repository discovery via `.well-known/duckdb-extension-repo.json`
- Support for DuckDB 2.0.1+ simplified repository registration by domain name
- Directory structure following DuckDB extension repository standards
- Security-first approach with private key protection

### Documentation

- Complete setup instructions for new repository maintainers
- Detailed guide for extension signing and verification
- Security best practices for key management
- Example workflows for CI/CD integration

## Repository Templates and Resources

This template is based on:
- [DuckDB Extension Template](https://github.com/duckdb/extension-template)
- [Example Extension Repository](https://carlopi.github.io/example-duckdb-extension-repository/)
- [DuckDB 2.0.1 Release](https://duckdb.org/2026/11/20/announcing-duckdb-201)

---

## Versioning Guide

### For Repository Maintainers

Use the following structure for extension versions:

```
v{DUCKDB_VERSION}/
└── {PLATFORM}/
    └── {EXTENSION_NAME}.duckdb_extension.gz
```

Examples:
- `v2.0.1/osx_arm64/myextension.duckdb_extension.gz`
- `v2.0.2/linux_amd64/myextension.duckdb_extension.gz`
- `c323c78907/osx_arm64/myextension.duckdb_extension.gz` (development builds)

### Supported Platforms

| Platform | Description | Directory |
|----------|-------------|-----------|
| macOS (Apple Silicon) | M1/M2/M3 Apple processors | `osx_arm64` |
| macOS (Intel) | Intel x86_64 processors | `osx_amd64` |
| Linux (x86_64) | Intel/AMD 64-bit | `linux_amd64` |
| Linux (ARM 64-bit) | ARM 64-bit processors | `linux_aarch64` |
| Windows (x86_64) | Intel/AMD 64-bit | `windows_amd64` |
| WebAssembly (EH) | With exception handling | `wasm_eh` |
| WebAssembly (MVP) | Minimal viable product | `wasm_mvp` |

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for how to contribute extensions or improvements to this template.

## License

MIT License - See [LICENSE](LICENSE) for details.
