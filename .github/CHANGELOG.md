# Changelog

All notable changes to this DuckDB Extension Repository Template will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed

- `.github/scripts/sign-extension.sh` now produces what DuckDB verifies: a 256-byte RSA-2048 PKCS#1 v1.5 signature over the
  SHA-256 of the per-1 MiB-segment SHA-256 digests, appended to the extension file. The previous version wrote a
  detached `.gz.sig` over the gzipped file, which DuckDB never reads; extensions signed that way failed at `LOAD`.
- Key generation documented as RSA-2048 (was 4096, which DuckDB rejects and whose signature does not fit the footer).
- Platform `linux_aarch64` renamed to `linux_arm64`, the string DuckDB uses; `wasm_threads`, `linux_amd64_musl` and
  `windows_arm64` added.
- `TEMPLATE-OVERVIEW.md` showed the pre-2.0.1 metadata field names.

### Added

- `RESIGN=1` to re-sign already signed builds (core, community, earlier key); WebAssembly builds signed and stored
  uncompressed as `.duckdb_extension.wasm`; the script verifies its own output, refuses non-2048-bit keys, and
  produces byte-identical output for the same input (`gzip -n`), so re-publishing commits nothing.
- `.github/workflows/publish.yml`: publish builds from other repositories' CI via `repository_dispatch` naming a
  run; a token able to dispatch is the whole authorization, nothing about the run is checked; version directory and
  platform read from each extension's footer; commits to `main` for GitHub Pages. Replaces the
  `publish-extension.yml` stub. The signing key is used by this workflow alone.
- `.github/workflows/gather.yml`: fetch named extensions for every platform from another repository (core,
  community, or any with the standard layout) into one artifact per extension and platform, with read-only permissions and no
  secrets; `publish.yml` then re-signs them under this repository's key. `.github/workflows/mirror.yml` runs the
  two in one run. Bootstraps a new repository and tests the whole chain without a producer.
- `.github/workflows/test.yml`: by hand, on what is already published here or at any prefix or host: install the
  DuckDB CLI of the version on a runner per platform, `CREATE EXTENSION REPOSITORY`, `INSTALL` and `LOAD` each
  extension, and check the pinned key is the published one.
- `publish.yml` option `versioned`: also place each extension at `<name>/<its version>/<version dir>/<platform>/`,
  the path `INSTALL <name> VERSION '...'` fetches; the version comes from the extension's footer.
- Documentation of development-build source-id directories, key pinning and rotation, GitHub Pages deployment.
- `docs/HOW-IT-WORKS.md`: the details moved out of the README (layout, platforms, discovery, each workflow).
- `.host/duckdb-extension-repo.json`: the host-side pointer (`version`, `repository_url`), filled by setup-key, to
  serve from a domain or `<user>.github.io` at `/.well-known/` so that `CREATE EXTENSION REPOSITORY <host>` works.
- `.github/scripts/setup-key.sh`: generate the RSA-2048 key into gitignored `.keys/signing-key-<uuid>.pem` (or take
  one with `--key`), write the public key and `repository_url` into `.well-known/duckdb-extension-repo.json`, the
  fingerprint and prefix into `index.html`, and set the `EXTENSION_REPO_SIGNING_KEY` secret with `gh`; repository
  and URL default from `origin`.

### Changed

- Everything that is not served content (README, docs, scripts, CHANGELOG, CONTRIBUTING) moved under
  `.github/`, so the site root holds only `.well-known/`, the version directories, `index.html` and `LICENSE`.

## [1.0.0] - 2026-11-23

### Added

- Initial repository template for DuckDB extension distribution
- `.well-known/duckdb-extension-repo.json` configuration file
- Directory structure for versioned and platform-specific extensions
- `.github/scripts/sign-extension.sh` for signing extensions with RSA keys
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

| Platform | Directory |
|----------|-----------|
| macOS (Apple Silicon) | `osx_arm64` |
| macOS (Intel) | `osx_amd64` |
| Linux (x86_64, glibc) | `linux_amd64` |
| Linux (ARM 64-bit, glibc) | `linux_arm64` |
| Linux (x86_64, musl, e.g. Alpine) | `linux_amd64_musl` |
| Linux (ARM 64-bit, musl) | `linux_arm64_musl` |
| Windows (x86_64) | `windows_amd64` |
| Windows (ARM 64-bit) | `windows_arm64` |
| Windows (x86_64, MinGW, used by the R package) | `windows_amd64_mingw` |
| WebAssembly (MVP), older DuckDB versions | `wasm_mvp` |
| WebAssembly (exception handling) | `wasm_eh` |
| WebAssembly (exception handling and threads) | `wasm_threads` |

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for how to contribute extensions or improvements to this template.

## License

MIT License - See [LICENSE](../LICENSE) for details.
