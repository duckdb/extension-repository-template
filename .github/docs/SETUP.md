# Setup Guide: Creating Your DuckDB 2.0.1+ Extension Repository

This guide walks you through setting up your own DuckDB 2.0.1+ extension repository for hosting and distributing extensions.

## Prerequisites

- A domain name (or IP address for testing)
- HTTPS support (required by DuckDB)
- OpenSSL for key generation
- Bash shell
- Access to sign your extensions (private key)

## Step 1: Generate the Signing Key

Every extension carries an RSA signature in its footer that DuckDB verifies at `LOAD`. The key **must be RSA-2048**:
DuckDB rejects other sizes, and the footer holds exactly 256 bytes of signature.

```bash
.github/scripts/setup-key.sh [--repo owner/repo] [--url https://...] [--key existing.pem] [--no-secret]
```

does Steps 1, 2 and the secret of Step 5 in one go: generates the key into the gitignored
`.keys/signing-key-<uuid>.pem` (never overwriting an earlier one; `--key` uses an existing key instead), writes
`.well-known/duckdb-extension-repo.json` and the fingerprint in `index.html`, and sets the
`EXTENSION_REPO_SIGNING_KEY` secret with `gh`. The repository defaults to `origin`'s and the URL to its GitHub Pages
address, `https://<owner>.github.io/<repo>`. Back the key file up, then commit `.well-known`, `.host` and `index.html`
**and push**: `publish.yml` runs against what is on `main` at GitHub, and a key committed only locally leaves the
served `.well-known` naming a key that did not sign the files. The rest of this step and Step 2 describe what it did.

The README's quick start is this whole guide as one pasteable block.

By hand:

```bash
openssl genrsa -out duckdb_private_key.pem 2048
openssl rsa -in duckdb_private_key.pem -pubout -out duckdb_public_key.pem
```

Keep the private key out of the repository, backed up: DuckDB pins the public key when a user creates the repository,
so a lost key means every user re-creates it. The `.gitignore` excludes `*.pem` as a backstop.

## Step 2: Configure the Repository Metadata

Update `.well-known/duckdb-extension-repo.json`:

```json
{
  "version": 1,
  "repository_url": "https://your-domain.com/your-repo",
  "signature_keys": [
    "-----BEGIN PUBLIC KEY-----\nMIIBIjANBgkqhkiG9w0B...\n-----END PUBLIC KEY-----"
  ]
}
```

- `repository_url`: where the version directories live, over HTTPS. For GitHub Pages this is
  `https://<user>.github.io/<repo>`. DuckDB fetches `<repository_url>/<version dir>/<platform>/<name>.duckdb_extension.gz`.
- `signature_keys`: the public key(s), each as PEM text with newlines escaped (`jq -Rs . duckdb_public_key.pem`).
- `version` must be `1`.

To let users name the repository by host (`CREATE EXTENSION REPOSITORY your-domain.com`, no setting needed), serve
the pointer `.host/duckdb-extension-repo.json`, which setup-key fills in, at
`https://your-domain.com/.well-known/duckdb-extension-repo.json`. DuckDB reads only `repository_url` from the host's
file, then reads and pins the keys from the file at `repository_url`. For a GitHub Pages site the host is
`<user>.github.io`, so the pointer goes into the `.well-known/` directory of your `<user>.github.io` repository (with a
`.nojekyll` file). See `.host/README.md`.

## Step 3: Directory Layout

```
<version dir>/<platform>/<name>.duckdb_extension.gz      # native platforms
<version dir>/<platform>/<name>.duckdb_extension.wasm    # wasm_* platforms, uncompressed
```

`<version dir>` is what `INSTALL` looks for: the DuckDB version the extension was built for (`v2.0.1`), or for a
development build of DuckDB its 10-character source id (`c323c78907`). `<platform>` is the extension's platform
string (`osx_arm64`, `linux_amd64`, `wasm_eh`, ...). Both are written in the extension's footer, so neither has to
be guessed: the signing script creates the directories, and the publish workflow reads both from the footer.

## Step 4: Sign and Place Extensions by Hand

```bash
.github/scripts/sign-extension.sh ~/keys/duckdb_private_key.pem build/my_extension.duckdb_extension v2.0.1 osx_arm64
# -> v2.0.1/osx_arm64/my_extension.duckdb_extension.gz

# an already signed build (core, community, or signed with a previous key): replace its signature
RESIGN=1 .github/scripts/sign-extension.sh ~/keys/duckdb_private_key.pem inet.duckdb_extension v2.0.1 linux_amd64
```

The script hashes the file the way DuckDB does, signs the hash, verifies the result, appends the 256-byte
signature and gzips (WebAssembly builds stay `.duckdb_extension.wasm`, uncompressed). Commit the result.
See [SIGNING.md](SIGNING.md) for the format.

## Step 5: Publish from Your Extensions' CI

`.github/workflows/publish.yml` publishes builds made in other repositories, so the signing key stays here and the
extension repositories never see it.

1. Store the private key as the repository secret `EXTENSION_REPO_SIGNING_KEY` (the full PEM text).
2. Give the producer a GitHub token that can send a `repository_dispatch` to this repository: a fine-grained personal
   access token with `contents: write` on this repository only, or a GitHub App installation. That token is the
   whole authorization. Whoever holds it could push to `main` here anyway, so there is no second list of producers,
   tokens or branches to keep.
3. In the producer's CI, send the dispatch. The workflow takes the run's artifacts as they are at that moment, so
   either dispatch once from a final job that `needs` every build job, or dispatch from each platform job as it
   finishes: re-signing an already published file yields identical bytes and commits nothing, and queued dispatches
   collapse to the newest one.
   ```yaml
   publish:
     needs: [build]          # every job that uploads an extension
     runs-on: ubuntu-latest
     steps:
       - name: Ask the extension repository to publish this run
         env:
           GH_TOKEN: ${{ secrets.EXTENSION_REPO_DISPATCH_TOKEN }}
         run: |
           gh api repos/<owner>/<this-repository>/dispatches \
             -f event_type=publish-extensions \
             -F 'client_payload[repository]=${{ github.repository }}' \
             -F 'client_payload[run_id]=${{ github.run_id }}'
   ```
   Optional fields: `client_payload[artifacts]`, a glob narrowing which artifacts are downloaded (default: all);
   `client_payload[versioned]=true`, to also place each extension at
   `<name>/<its version>/<version dir>/<platform>/`, the path `INSTALL <name> VERSION '<its version>' FROM <repo>`
   fetches. The extension's version is read from its footer. The plain path is always written as well, so the
   versioned copy is an archive of what was latest when it was published.

The workflow downloads the run's artifacts; takes every file in them that has a DuckDB extension footer; reads version directory and platform from that footer; re-signs
it with this repository's key; places it; and commits to `main`. A maintainer can also run it by hand (Actions →
publish → Run workflow) with a repository and run id.

To revoke a producer, revoke its token.

## Step 5b: Mirror from Another Repository (Bootstrapping and Testing)

`.github/workflows/mirror.yml` (Actions → mirror → Run workflow) gathers and publishes in one run. Its inputs:

- `base`: a repository with the standard layout, e.g. `https://extensions.duckdb.org` or
  `https://community-extensions.duckdb.org`
- `version`: the version directory, e.g. `v2.0.1`
- `extensions`: names, e.g. `httpfs, inet`
- `platforms`: `*` (default) tries every DuckDB platform and a missing one is not an error; a list requires every
  listed platform to have every extension, or the run fails

- `versioned`: also place at `<name>/<extension version>/...` (see Step 5)

It is two reusable workflows called in sequence. `gather.yml`, with read-only permissions and no secrets, fetches
each `<base>/<version>/<platform>/<name>` that exists (WebAssembly platforms as `.duckdb_extension.wasm`), checks
that each footer says that version and platform, and uploads one artifact per extension and platform, named
`gathered-<version>-<platform>-<extension>`. `publish.yml`, the only job with the key and write permission, then
publishes this very run. Each can also be run alone: gather first, then

```bash
gh workflow run publish.yml -f repository=<owner>/<this-repo> -f run_id=<the gather run id>
```

`publish.yml` re-signs everything it publishes, so the gathered extensions end up signed with your key, and users
of your repository verify them against your key alone.

This is how to **bootstrap** a new repository with core or community extensions, and how to **test** the whole
chain (secret, signing, layout, GitHub Pages, `CREATE EXTENSION REPOSITORY`, `INSTALL`, `LOAD`) before any
extension of your own exists.

## Step 6: Deploy

**GitHub Pages** (what the publish workflow assumes):

```bash
gh api -X POST repos/<owner>/<repo>/pages -f build_type=legacy -f 'source[branch]=main' -f 'source[path]=/'
```

or Settings → Pages → Source "Deploy from a branch" → `main`, `/ (root)`. The site is
`https://<owner>.github.io/<repo>`, which is the `repository_url`; the first deploy takes a minute or two, and every
commit `publish.yml` makes is deployed the same way. The `.nojekyll` file makes Pages serve the `.well-known`
directory.

**Any HTTPS web server**: serve the repository tree as static files.

```bash
rsync -avz --exclude .git . user@your-domain.com:/var/www/duckdb-extensions/
```

Ensure HTTPS works, `.well-known/duckdb-extension-repo.json` is served, and `.gz` files are served as-is (no
transparent decompression and no second `Content-Encoding`).

## Step 7: Verify Setup

`.github/workflows/test.yml` does this on GitHub's runners. Run it by hand, with defaults that test this repository
as published, or with a repository (prefix, or host with `by_host`), a DuckDB version, extensions and platforms: it installs that DuckDB
CLI, waits for Pages to serve the committed files, runs `CREATE EXTENSION REPOSITORY`, `INSTALL` and `LOAD` for each
extension, and checks the pinned fingerprint is the key in `.well-known`. Platforms with a runner: `linux_amd64`,
`linux_arm64`, `osx_arm64`, `osx_amd64`, `windows_amd64`, `windows_arm64`.

By hand:

```bash
# Check the metadata file is accessible
curl -v https://your-domain.com/.well-known/duckdb-extension-repo.json

# Check an extension file exists
curl -I https://your-domain.com/v2.0.1/osx_arm64/my_extension.duckdb_extension.gz
```

## Step 8: Register with DuckDB 2.0.1+

Users create the repository once with **DuckDB 2.0.1 or later**, then install from it:

```sql
-- By host, if your domain serves the host-side .well-known file (Step 2); allowed by default
CREATE EXTENSION REPOSITORY your-domain.com;
INSTALL my_extension FROM your-domain.com;
LOAD my_extension FROM your-domain.com;

-- By prefix, e.g. a GitHub Pages project site; needs an explicit opt-in because the name vouches for nobody
SET allow_extension_repositories = 'allowed';
CREATE EXTENSION REPOSITORY myrepo WITH PREFIX 'https://<user>.github.io/<repo>';
INSTALL my_extension FROM myrepo;
LOAD my_extension FROM myrepo;
```

`CREATE EXTENSION REPOSITORY` prints the fingerprint of the key it pinned. Publish yours (see `index.html`) so users
can compare.

**Note**: This template targets **DuckDB 2.0.1+**. The `.well-known/duckdb-extension-repo.json` metadata file format used here is specific to DuckDB 2.0.1 and later.

## Configuration Options in DuckDB 2.0.1+

The `allow_extension_repositories` setting says which repositories a user may create, and which existing ones are
trusted. While the database runs it moves one way only: the `hosts` default can be opened up to `allowed`, and any
value can be tightened, but no step is reverted in the session.

| Value | Create by host | Create by prefix | Meaning |
|-------|----------------|------------------|---------|
| `hosts` (default) | yes | no | a host's own `.well-known` file says who is trusted |
| `allowed` | yes | yes | any repository, the user takes responsibility for the key |
| `hosts_only` | yes | no | and repositories created by prefix earlier are not trusted either |
| `forbidden` | no | no | no external repositories at all |

Serving the host-side `.well-known` file on your own domain (Step 2) is therefore what lets users add your repository
without changing any setting.

## Supported Platforms

Build and sign extensions for the platforms you support:

| Platform | Description |
|----------|-------------|
| `osx_arm64` | macOS (Apple Silicon) |
| `osx_amd64` | macOS (Intel) |
| `linux_amd64` | Linux (x86_64, glibc) |
| `linux_arm64` | Linux (ARM 64-bit, glibc) |
| `linux_amd64_musl` | Linux (x86_64, musl, e.g. Alpine) |
| `linux_arm64_musl` | Linux (ARM 64-bit, musl) |
| `windows_amd64` | Windows (x86_64) |
| `windows_arm64` | Windows (ARM 64-bit) |
| `windows_amd64_mingw` | Windows (x86_64, MinGW, used by the R package) |
| `wasm_mvp` | WebAssembly (MVP), older DuckDB versions |
| `wasm_eh` | WebAssembly (exception handling) |
| `wasm_threads` | WebAssembly (exception handling and threads) |

The directory name is the platform string in the extension's footer; any other platform string DuckDB may produce works the same way.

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
- Verify the public key in `.well-known/duckdb-extension-repo.json` matches the private key that signed the file
- Users pin keys when they create the repository: if the key changed since, they must `DROP` and re-create it
- Re-sign with `RESIGN=1` if the input was already signed, otherwise two signatures are stacked

### "Platform not available"
- Verify the extension file exists in the correct platform directory
- Check the directory structure: `<version dir>/<platform>/<name>.duckdb_extension.gz`, where both names come from the extension's footer
- Ensure the file is gzipped (native platforms) or an uncompressed `.duckdb_extension.wasm` (wasm platforms)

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
