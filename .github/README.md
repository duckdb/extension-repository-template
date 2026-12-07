# DuckDB Extension Repository Template

A template for hosting DuckDB extensions under your own signing key, for **DuckDB 2.0.1 and later**: a static tree
that GitHub Pages (or any HTTPS server) serves, workflows that sign and publish into it, and a check that what is
served loads. Users then run `CREATE EXTENSION REPOSITORY` once and `INSTALL ... FROM` it.

## Quick Start

1. **Make a repository from this template** (GitHub: "Use this template") and clone it.

2. **Create the key and configure the repository**
   ```bash
   .github/scripts/setup-key.sh          # --repo owner/repo, --url https://..., --key existing.pem, --no-secret
   ```
   generates an RSA-2048 key into the gitignored `.keys/signing-key-<uuid>.pem` (back it up), writes the public key
   and `repository_url` into `.well-known/duckdb-extension-repo.json`, the fingerprint into `index.html`, and sets the
   `EXTENSION_REPO_SIGNING_KEY` secret on the repository `origin` points to, with the URL defaulting to its GitHub
   Pages address. Commit the files.

3. **Publish extensions.** Only `publish.yml` holds the key; it takes the artifacts of a workflow run, re-signs every
   extension in them, places each by its footer and commits.
   - From the CI that builds your extensions: have it send a `repository_dispatch` naming its run. A token able to
     do that is the whole authorization.
   - From another repository, e.g. to bootstrap with core extensions: run `mirror.yml` with
     `https://extensions.duckdb.org`, `v2.0.1` and names such as `httpfs`.
   - By hand: `.github/scripts/sign-extension.sh <key.pem> <file.duckdb_extension> <version dir> <platform>`.

4. **Serve it with GitHub Pages**
   ```bash
   gh api -X POST repos/<owner>/<repo>/pages -f build_type=legacy -f 'source[branch]=main' -f 'source[path]=/'
   ```
   or Settings → Pages → Deploy from a branch → `main`, `/ (root)`. Every commit `publish.yml` makes is deployed.

5. **Check it**: run `test.yml`. On a runner per platform it installs that DuckDB version, creates the repository,
   installs and loads each extension, and checks the pinned key is yours.

6. **Give it a host name** (optional): drop `.host/duckdb-extension-repo.json`, which setup-key filled in, at
   `https://<your-domain>/.well-known/duckdb-extension-repo.json`, on any domain you control or in your
   `<user>.github.io` repository (with a `.nojekyll`). That is all: users then write
   `CREATE EXTENSION REPOSITORY <your-domain>` with no setting, and DuckDB follows the pointer here. Same shape as
   [duckdb.org's](https://duckdb.org/.well-known/duckdb-extension-repo.json), which points to extensions.duckdb.org.

## For users of your repository

By **host**, once step 6 is done: works out of the box.

```sql
CREATE EXTENSION REPOSITORY your-domain.com;        -- prints the key fingerprint; compare with the one you publish
INSTALL my_extension FROM your-domain.com;
LOAD my_extension FROM your-domain.com;
```

By **prefix**, e.g. a GitHub Pages project site: the user opts in first, since a URL vouches for nobody.

```sql
SET allow_extension_repositories = 'allowed';
CREATE EXTENSION REPOSITORY myrepo WITH PREFIX 'https://<owner>.github.io/<repo>';
INSTALL my_extension FROM myrepo;
LOAD my_extension FROM myrepo;
```

## Documentation

- [HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md): what is served, how DuckDB finds and trusts it, platforms, each workflow
- [SETUP.md](docs/SETUP.md): step by step, including publishing from a producer's CI and the access setting
- [SIGNING.md](docs/SIGNING.md): the signature DuckDB verifies, keys, pinning and rotation
- [USAGE.md](docs/USAGE.md): the user's side in detail
- [CONTRIBUTING.md](CONTRIBUTING.md), [CHANGELOG.md](CHANGELOG.md)

## Resources

- [DuckDB extension repositories](https://duckdb.org/docs/stable/extensions/extension_repositories)
- [Building extensions](https://github.com/duckdb/extension-template)
- [A live repository with this layout](https://carlopi.github.io/example-duckdb-extension-repository/)

## License

MIT, see [LICENSE](../LICENSE). Extensions you publish keep their own licenses.
