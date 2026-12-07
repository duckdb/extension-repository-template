# DuckDB Extension Repository Template

A template for hosting DuckDB extensions under your own signing key, for **DuckDB 2.0.1 and later**: a static tree
that GitHub Pages (or any HTTPS server) serves, workflows that sign and publish into it, and a check that what is
served loads. Users then run `CREATE EXTENSION REPOSITORY` once and `INSTALL ... FROM` it.

## Quick Start

From nothing to a public repository serving an extension under your key. Needs `gh`, logged in; paste it as is,
after setting the first line.

```bash
owner=<you>; repo=<name>

# 1. a repository from this template
gh repo create $owner/$repo --template duckdb/extension-repository-template --public --clone && cd $repo

# 2. key into .keys/ (gitignored, back it up), public key and URL into .well-known/, pointer into .host/,
#    fingerprint into index.html, EXTENSION_REPO_SIGNING_KEY secret; then commit and push
.github/scripts/setup-key.sh
git add .well-known .host index.html && git commit -m "Public key" && git push

# 3. serve main with GitHub Pages
gh api -X POST repos/$owner/$repo/pages -f build_type=legacy -f 'source[branch]=main' -f 'source[path]=/'

# 4. publish something: here waddle for 2.0.1, re-signed under your key. Any extension from any repository with the
#    standard layout works; your own CI can dispatch publish.yml instead (docs/SETUP.md)
gh workflow run mirror -f base=https://extensions.duckdb.org -f version=v2.0.1 -f extensions=waddle -f 'platforms=*'
sleep 5 && gh run watch $(gh run list --workflow mirror --limit 1 --json databaseId --jq '.[0].databaseId')

# 5. it is served (Pages takes a minute after each commit)
curl -fsSL https://$owner.github.io/$repo/.well-known/duckdb-extension-repo.json

# 6. and it loads on every platform with a runner
gh workflow run test
```

Then, in DuckDB 2.0.1 or later, once per machine (the repository's SQL name is an identifier, so no hyphens):

```sql
SET allow_extension_repositories = 'allowed';
CREATE EXTENSION REPOSITORY myrepo WITH PREFIX 'https://<owner>.github.io/<repo>';   -- prints the key fingerprint
```

and to use it:

```sql
INSTALL waddle FROM myrepo;
LOAD waddle FROM myrepo;
```

**Optional, a host name**: serve `.host/duckdb-extension-repo.json` at
`https://<your-domain>/.well-known/duckdb-extension-repo.json`, on a domain you control or in your `<user>.github.io`
repository (with a `.nojekyll`). Users then write `CREATE EXTENSION REPOSITORY <your-domain>` with no setting, and
DuckDB follows the pointer here. Same shape as [duckdb.org's](https://duckdb.org/.well-known/duckdb-extension-repo.json).

Only `publish.yml` ever holds the key. It takes the artifacts of a workflow run, re-signs every extension in them,
places each by its footer and commits; `mirror` feeds it from another repository, a producer's CI feeds it by
`repository_dispatch`, and `.github/scripts/sign-extension.sh` does the same by hand.

## For users of your repository

By **host**, once the pointer is served: works out of the box.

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
