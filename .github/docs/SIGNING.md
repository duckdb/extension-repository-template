# Extension Signing and Security

How DuckDB verifies an extension, how this repository signs one, and how to keep the key.

## What DuckDB checks

Every DuckDB extension file ends with a 512-byte footer: eight 32-byte metadata fields (among them the DuckDB version
it was built for, its platform and a format magic), followed by a **256-byte RSA signature**. At `LOAD`, DuckDB:

1. splits the file, minus the last 256 bytes, into 1 MiB segments and takes the SHA-256 of each;
2. concatenates those digests and takes the SHA-256 of the result;
3. verifies the last 256 bytes as an RSA-2048 PKCS#1 v1.5 signature over that hash, with each key pinned for the
   repository the extension was installed from.

Consequences:

- The signature lives **inside** the extension file. There is no detached `.sig` file; DuckDB would ignore one.
- The key **must be RSA-2048**. DuckDB rejects other sizes when the repository is created, and a longer key would
  produce a signature that does not fit the 256-byte slot.
- The `.gz` is only transport. DuckDB decompresses, then verifies the decompressed file.
- An already signed extension (a core build, a community build) can be **re-signed**: drop its last 256 bytes, sign,
  append. The metadata fields are untouched.

## Key generation

```bash
openssl genrsa -out duckdb_private_key.pem 2048
openssl rsa -in duckdb_private_key.pem -pubout -out duckdb_public_key.pem
```

Keep `duckdb_private_key.pem` outside this repository, or in it only as the GitHub Actions secret
`EXTENSION_REPO_SIGNING_KEY` (see [SETUP.md](SETUP.md)). `.gitignore` excludes `*.pem` as a backstop.

### Publishing the public key

`.well-known/duckdb-extension-repo.json` lists the public key(s) that sign this repository:

```json
{
  "version": 1,
  "repository_url": "https://your-domain.com/your-repo",
  "signature_keys": [
    "-----BEGIN PUBLIC KEY-----\nMIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8A...\n-----END PUBLIC KEY-----"
  ]
}
```

The key is the PEM text with its newlines escaped as `\n`:

```bash
jq -Rs '.' duckdb_public_key.pem
```

Its fingerprint, which `CREATE EXTENSION REPOSITORY` prints and users compare against what you publish:

```bash
openssl pkey -pubin -in duckdb_public_key.pem -outform DER | openssl dgst -sha256
```

## Signing with the script

```bash
.github/scripts/sign-extension.sh <private key.pem> <extension.duckdb_extension[.wasm]> <version dir> <platform>

# a fresh, unsigned build
.github/scripts/sign-extension.sh ~/keys/duckdb_private_key.pem build/my_extension.duckdb_extension v2.0.1 osx_arm64
# -> v2.0.1/osx_arm64/my_extension.duckdb_extension.gz

# an already signed build (core, community, or signed with a previous key): replace its signature
RESIGN=1 .github/scripts/sign-extension.sh ~/keys/duckdb_private_key.pem inet.duckdb_extension v2.0.1 linux_amd64

# WebAssembly: stays .duckdb_extension.wasm, stored uncompressed
.github/scripts/sign-extension.sh ~/keys/duckdb_private_key.pem build/my_extension.duckdb_extension.wasm v2.0.1 wasm_eh
# -> v2.0.1/wasm_eh/my_extension.duckdb_extension.wasm
```

`<version dir>` is the directory `INSTALL` looks in: the DuckDB version the extension was built for (`v2.0.1`), or
for a development build of DuckDB its 10-character source id (`c323c78907`). Both are in the extension's footer; the
publish workflow reads them from there instead of taking them as arguments.

The script signs, verifies the result with the public key derived from the private one, and places the file. It
refuses a key that does not produce a 256-byte signature.

WebAssembly builds are stored uncompressed because GitHub Pages cannot set the `Content-Encoding: br` header the
core repository serves its brotli-compressed `.wasm` files with; the Pages CDN compresses on the wire anyway.

## Signing by hand

The same steps as the script, for when you want to see them:

```bash
ext=my_extension.duckdb_extension
# 1. (only if already signed) strip the old signature
head -c $(( $(stat -f%z "$ext" 2>/dev/null || stat -c%s "$ext") - 256 )) "$ext" > unsigned

# 2. hash: SHA-256 of each 1 MiB segment, concatenated, then SHA-256 of that
split -b 1048576 unsigned chunk_
for f in chunk_*; do openssl dgst -binary -sha256 "$f"; done > concat
openssl dgst -binary -sha256 concat > hash

# 3. sign the hash (PKCS#1 v1.5, 256 bytes)
openssl pkeyutl -sign -inkey duckdb_private_key.pem -in hash -pkeyopt digest:sha256 -out sig

# 4. append and place
cat unsigned sig > "$ext"
gzip -9 "$ext"
mkdir -p v2.0.1/osx_arm64 && mv "$ext.gz" v2.0.1/osx_arm64/
```

## Verifying a published file

```bash
gunzip -c v2.0.1/osx_arm64/my_extension.duckdb_extension.gz > ext
size=$(stat -f%z ext 2>/dev/null || stat -c%s ext)
head -c $((size - 256)) ext > body; tail -c 256 ext > sig
split -b 1048576 body chunk_
for f in chunk_*; do openssl dgst -binary -sha256 "$f"; done > concat
openssl dgst -binary -sha256 concat > hash
openssl pkeyutl -verify -pubin -inkey duckdb_public_key.pem -in hash -sigfile sig -pkeyopt digest:sha256
# -> Signature Verified Successfully
```

Or simply, in DuckDB, `CREATE EXTENSION REPOSITORY` for the repository and `INSTALL`/`LOAD` the extension; a bad
signature is refused at `LOAD`.

## Keys are pinned

DuckDB fetches `signature_keys` **once**, when the repository is created, and pins them. `INSTALL`, `LOAD` and
`UPDATE EXTENSIONS` only use the pinned keys; there is no expiry and no revocation. So:

- **Adding a key** to `signature_keys` only reaches users who create the repository after the change. Existing
  users keep verifying against the old set; extensions signed with the new key fail for them until they
  `DROP EXTENSION REPOSITORY` and create it again.
- **Rotating**: generate the new RSA-2048 pair, list the new public key in `signature_keys` (keep the old one
  there while old-signed files remain), re-sign the files with `RESIGN=1`, update the published fingerprint,
  and tell users to drop and re-create the repository.
- **Compromise**: treat as rotation, remove the compromised key from `signature_keys`, re-sign everything, and
  announce; users who created the repository before the change must re-create it to stop trusting the old key.

## Key handling in CI

`.github/workflows/publish.yml` is the only place that signs automatically. It reads the private key from the
`EXTENSION_REPO_SIGNING_KEY` secret into a file under `$RUNNER_TEMP` with mode 600, signs, and deletes it. The key
never reaches the producers whose builds are published; they only hold a GitHub token that can dispatch to this
repository, revocable on its own. See [SETUP.md](SETUP.md).

## Troubleshooting

- **DuckDB refuses the extension at LOAD** ("signature mismatch", "failed to verify"): the file was signed with a key
  that is not in the pinned set. Check that `.well-known/duckdb-extension-repo.json` lists the key that signed it,
  and that the user's repository was created after that key was listed (otherwise drop and re-create it).
- **The script says "signature is not 256 bytes"**: the key is not RSA-2048.
- **"has no DuckDB extension footer"** (publish workflow): the artifact is not a built extension, or is truncated.
- **A re-signed core extension does not load**: `RESIGN=1` was omitted, so the old signature was kept as payload and
  a second one appended; sign again with `RESIGN=1` from the original file.

## Resources

- [Extension repositories](https://duckdb.org/docs/stable/extensions/extension_repositories) (consumer side: `CREATE EXTENSION REPOSITORY`, access settings)
- [Example repository](https://carlopi.github.io/example-duckdb-extension-repository/) built with this layout
- `scripts/verify-extension-signing.sh` in the DuckDB source tree checks the same signature
