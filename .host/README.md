# The host-side pointer

`CREATE EXTENSION REPOSITORY your-domain.com;` makes DuckDB read
`https://your-domain.com/.well-known/duckdb-extension-repo.json`, take its `repository_url`, and from there behave
as `WITH PREFIX '<repository_url>'`: keys are read and pinned from the prefix's own `.well-known` file, which this
repository serves. The host's file only says where the repository is, and the fact that it is served over https from
that host is what makes it the host's statement. Because the name is a host, DuckDB allows it under the default
`allow_extension_repositories = 'hosts'`; a bare prefix needs the user to opt in with `'allowed'`.

`duckdb-extension-repo.json` here is that pointer, filled in by `.github/scripts/setup-key.sh` with this
repository's `repository_url`, in the same shape as <https://duckdb.org/.well-known/duckdb-extension-repo.json>
(which points duckdb.org at extensions.duckdb.org). It is not read from this location. Put a copy at:

- **your own domain**: `https://your-domain.com/.well-known/duckdb-extension-repo.json`, served over https;
- **your GitHub user site**: the repository `<user>.github.io`, as `.well-known/duckdb-extension-repo.json`, with a
  `.nojekyll` file at its root so Pages serves the dot-directory. Then `CREATE EXTENSION REPOSITORY <user>.github.io`
  reaches this repository.

If instead this whole tree is served at a domain's root, the root `.well-known/duckdb-extension-repo.json` is both
the host's file and the prefix's, and this pointer is not needed.

Check it with `.github/workflows/test.yml`, `repository = your-domain.com`, `by_host = true`.
