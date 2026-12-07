# How This Works

The details behind the [README](../README.md): what is served, how DuckDB finds and trusts it, and what each piece of
the repository does.

## What DuckDB fetches

A repository is a prefix, `<repository_url>`, under which DuckDB expects exactly two kinds of things:

- `<repository_url>/.well-known/duckdb-extension-repo.json`: `{"version": 1, "repository_url": "...", "signature_keys": ["<PEM>", ...]}`.
  Read once, when a user runs `CREATE EXTENSION REPOSITORY`; the keys are pinned from then on.
- `<repository_url>/<version dir>/<platform>/<name>.duckdb_extension.gz` (`.duckdb_extension.wasm`, uncompressed, for
  `wasm_*` platforms): what `INSTALL <name> FROM <repo>` downloads. `<version dir>` is `v` + the DuckDB release
  (`v2.0.1`), or the 10-character source id of a development build; `<platform>` is DuckDB's platform string. Both are
  written in every extension's footer, and the publish workflow reads them from there.
- With `INSTALL <name> VERSION '<v>' FROM <repo>`, the path is `<name>/<v>/<version dir>/<platform>/<name>...` instead;
  `publish.yml` writes that layout too when asked (`versioned`), taking `<v>` from the footer.

Every extension file ends with a 512-byte footer: eight 32-byte fields (DuckDB version, platform, the extension's
own version, ABI, a magic) followed by a 256-byte RSA-2048 signature over the rest of the file. `LOAD` verifies that
signature against the pinned keys. [SIGNING.md](SIGNING.md) has the exact computation.

## Repository Structure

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

Extensions are organized by platform:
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

The platform directory name is the extension's own platform string, as written in its footer; the publish workflow
reads it from there. Any other platform string DuckDB may produce (`linux_arm64_android`, ...) works the same way.

Only platforms with a GitHub runner are exercised by `test.yml` (`linux_amd64`, `linux_arm64`, `osx_arm64`,
`osx_amd64`, `windows_amd64`, `windows_arm64`); the others rely on the signature check done when they were signed.

## How users find the repository

1. **By host** (DuckDB 2.0.1+, allowed by default):
   ```sql
   CREATE EXTENSION REPOSITORY your-domain.com;
   ```
   DuckDB reads `https://your-domain.com/.well-known/duckdb-extension-repo.json`, takes `repository_url` from it,
   then reads and pins the keys from `<repository_url>/.well-known/duckdb-extension-repo.json`.

2. **By prefix** (requires `SET allow_extension_repositories = 'allowed'`, since the name says nothing about who is
   trusted):
   ```sql
   CREATE EXTENSION REPOSITORY myrepo WITH PREFIX 'https://your-domain.com/your-repo';
   -- or, if the prefix does not serve a metadata file:
   CREATE EXTENSION REPOSITORY myrepo WITH PREFIX 'https://your-domain.com/your-repo' USING PUBLIC KEY '<PEM>';
   ```

Host first, prefix as the fallback: a host's own `.well-known` file is a statement by whoever controls the domain, so
DuckDB trusts it under the default `allow_extension_repositories = 'hosts'`. A prefix is just a URL, so the user has
to opt in with `'allowed'`. A GitHub Pages project site has no host of its own (`<user>.github.io` is the user site),
so it is reached by prefix, or by host once the pointer `.host/duckdb-extension-repo.json` (two fields: `version`,
`repository_url`) is served from the user site or a custom domain at `/.well-known/` (see `.host/README.md`).

## The moving parts

- **`publish.yml`** is the only place the signing key exists (secret `EXTENSION_REPO_SIGNING_KEY`). Given a
  repository and a workflow run id, by `repository_dispatch` from a producer's CI or by hand, it downloads the run's
  artifacts, takes every file with a DuckDB extension footer, re-signs it with the key, places it by the footer and
  commits to `main`. Whoever can send the dispatch has write access here, and that is the whole authorization: no
  allowlist, no second token, nothing checked about the run. Re-signing an already published file yields identical
  bytes (deterministic signature, `gzip -n`), so a producer may dispatch once per platform job; repeats commit nothing.
- **`gather.yml`** is read-only, with no secrets: given another repository's prefix, a version and extension names,
  it downloads what exists for each platform (`*` = all; a miss is not an error unless the platform was listed),
  checks each footer, and uploads one artifact per extension and platform.
- **`mirror.yml`** calls gather, then publish on its own run: core or community extensions re-signed under this
  repository's key. It is how a new repository bootstraps and how the whole chain is tested without a producer.
- **`test.yml`**, run by hand: on a runner per platform, install that DuckDB version, `CREATE EXTENSION REPOSITORY`
  (by prefix or host), `INSTALL` each extension in one process and `LOAD` it in a fresh one, so the signature of this
  repository's copy is what gets verified even for httpfs (which DuckDB loads from core to fetch an https prefix),
  and check the pinned fingerprint is the key published here.
- **`scripts/setup-key.sh`** creates the key into the gitignored `.keys/signing-key-<uuid>.pem`, writes the public
  key and `repository_url` into `.well-known`, the fingerprint into `index.html`, and sets the secret.
- **`scripts/sign-extension.sh`** is the signing itself, usable by hand: hash the way DuckDB does, sign, verify,
  append, gzip, place.
- **GitHub Pages** serves `main` as static files; `.nojekyll` keeps the `.well-known` directory served.

## Where things come from

- Extension repositories: DuckDB PR #24777 (2.0.0) and #28719 (2.0.1, the host form).
- `src/main/extension/extension_repository_manager.cpp`: metadata file, key pinning, access setting.
- `src/main/extension/extension_install.cpp` (`ExtensionUrlTemplate`): the URL layout.
- `src/main/extension/extension_load.cpp` (`ParseExtensionMetaData`): the footer fields.
- [carlopi.github.io/example-duckdb-extension-repository](https://carlopi.github.io/example-duckdb-extension-repository/): a live repository with this layout.
