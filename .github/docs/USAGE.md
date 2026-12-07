# Usage Guide: How Users Install Extensions from Your Repository

This guide explains how users will interact with your DuckDB 2.0.1+ extension repository.

## Prerequisites

- DuckDB 2.0.1 or later
- Your repository deployed on a domain with HTTPS
- At least one signed extension in the repository

## Two Ways to Use Your Repository

### Method 1: By Domain Name (DuckDB 2.0.1+, Recommended)

The simplest way. Users only need to know your domain name.

#### Create the Repository

```sql
CREATE EXTENSION REPOSITORY your-domain.com;
```

DuckDB automatically:
1. Fetches `https://your-domain.com/.well-known/duckdb-extension-repo.json`
2. Verifies the public key
3. Displays the key fingerprint for the user to verify

Expected output:
```
Public key fingerprint: sha256:abc123def456789...
```

#### Install an Extension

```sql
INSTALL inet FROM your-domain.com;
```

DuckDB:
1. Looks up `your-domain.com` in registered repositories
2. Finds the latest version compatible with this DuckDB version
3. Downloads the extension for your platform
4. Verifies the signature
5. Installs it locally

#### Load the Extension

```sql
LOAD inet FROM your-domain.com;
```

The extension is now ready to use:

```sql
SELECT inet_aton('192.168.1.1');
SELECT inet_ntoa(2130706433);
```

### Method 2: By URL

For users who prefer explicit control or need to work with proxies/firewalls.

#### Create the Repository

A prefix is just a URL, so the user opts in first (the `hosts` default can be opened to `allowed` at run time):

```sql
SET allow_extension_repositories = 'allowed';
CREATE EXTENSION REPOSITORY myrepo 
  WITH PREFIX 'https://your-domain.com'
  USING PUBLIC KEY '-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA...
-----END PUBLIC KEY-----';
```

Options:
- **PREFIX**: Full HTTPS URL to your repository (required, must end with `/`)
- **USING PUBLIC KEY**: Explicit public key (optional; if omitted, DuckDB fetches from `.well-known` file)

#### Install and Load

```sql
INSTALL inet FROM myrepo;
LOAD inet FROM myrepo;
```

## Security & Verification

### Public Key Fingerprint

When creating a repository, DuckDB displays the SHA256 fingerprint of your public key:

```sql
CREATE EXTENSION REPOSITORY your-domain.com;
-- Output:
-- Public key fingerprint: sha256:cb472b254c1895bbbba12a72c0102b764d42a256d5108d9062c2f898fb17dd78
```

**Users should:**
1. Compare this fingerprint against your published key on your website
2. Only proceed if they match
3. Keep this fingerprint for future reference

### Signature Verification

Every extension is cryptographically signed:
- The signature is the last 256 bytes of the extension file itself, inside the `.gz`
- DuckDB verifies it at `LOAD` against the keys pinned when the repository was created
- If verification fails, the extension does not load

Users don't need to manually verify - DuckDB does it automatically.

## Useful DuckDB Commands

### List All Extensions

```sql
-- All extensions (including system extensions)
SELECT * FROM duckdb_extensions();

-- Only from your repository
SELECT * FROM duckdb_extensions() 
  WHERE repository = 'your-domain.com';
```

### List Registered Repositories

```sql
SELECT * FROM duckdb_extension_repositories();

-- Output columns:
-- - repository_name: Name used to reference it (e.g., 'your-domain.com')
-- - type: 'USER_PROVIDED' or 'BUILT_IN'
-- - prefix: Repository URL
-- - host: Domain name (if registered by domain)
```

### Get Extension Details

```sql
SELECT * FROM duckdb_extensions() WHERE extension_name = 'inet';

-- Output columns:
-- - extension_name: 'inet'
-- - loaded: true/false
-- - installed: true/false
-- - version: Extension version
-- - repository: Repository it came from
-- - signature_key_fingerprint: SHA256 fingerprint
```

### Check Installation Status

```sql
-- Is the extension installed?
SELECT installed FROM duckdb_extensions() 
  WHERE extension_name = 'inet';

-- Is it loaded?
SELECT loaded FROM duckdb_extensions() 
  WHERE extension_name = 'inet';
```

## Workflow Examples

### Example 1: First Time Setup

```sql
-- Step 1: Create repository (once)
CREATE EXTENSION REPOSITORY your-domain.com;

-- Step 2: Install extension
INSTALL inet FROM your-domain.com;

-- Step 3: Load extension
LOAD inet FROM your-domain.com;

-- Step 4: Use it
SELECT inet_aton('127.0.0.1') AS ip_address;

-- Output: 2130706433
```

### Example 2: Multiple Extensions

```sql
-- Register your repository by prefix (by host needs no SET)
SET allow_extension_repositories = 'allowed';
CREATE EXTENSION REPOSITORY myexts WITH PREFIX 'https://your-domain.com';

-- Install multiple extensions
INSTALL inet FROM myexts;
INSTALL httpfs FROM myexts;
INSTALL json FROM myexts;

-- Load them all
LOAD inet FROM myexts;
LOAD httpfs FROM myexts;
LOAD json FROM myexts;

-- Verify they're loaded
SELECT extension_name, loaded 
FROM duckdb_extensions() 
WHERE repository = 'myexts';
```

### Example 3: Version-Specific Installation

```sql
-- DuckDB automatically selects the right version
CREATE EXTENSION REPOSITORY your-domain.com;

-- If you have v2.0.1 and v2.0.2 extensions:
-- - On DuckDB 2.0.1, it installs from v2.0.1/
-- - On DuckDB 2.0.2, it installs from v2.0.2/
INSTALL inet FROM your-domain.com;
```

## Troubleshooting

### "Repository not found"

```
Binder Error: 'your-domain.com' is not a known repository name
```

**Solution**: Create the repository first:
```sql
CREATE EXTENSION REPOSITORY your-domain.com;
```

### "Cannot read .well-known file"

```
IO Error: Failed to read the host's metadata file 'https://your-domain.com/.well-known/duckdb-extension-repo.json'
```

**Solution**: 
- Verify your domain is accessible via HTTPS
- Check that the `.well-known` file exists and is readable
- Test with: `curl https://your-domain.com/.well-known/duckdb-extension-repo.json`

### "Invalid signature"

```
IO Error: Failed to verify extension signature
```

**Cause**: Extension file or signature is corrupted, or public key doesn't match

**Solution**:
- Verify the extension file wasn't corrupted during transfer
- Regenerate and re-sign the extension
- Confirm the public key in `.well-known` matches what signed the extension

### "Extension not found"

```
IO Error: Extension 'my_extension' not found
```

**Solution**:
- Verify the extension file exists in the right directory:
  `v2.0.1/osx_arm64/my_extension.duckdb_extension.gz`
- Check that you're on the right platform (run `SELECT version()` to confirm)
- Verify the extension name is spelled correctly

### "Platform not available"

```
IO Error: No binary available for your platform
```

**Solution**: 
- Ensure you built the extension for your platform
- Check what platform you're on: 
  ```sql
  SELECT current_setting('platform');
  ```
- Ask the repository maintainer to build for your platform

## Performance Notes

### First Time Load
- Creating a repository fetches the metadata file (~1-2 seconds)
- Installing an extension downloads the binary (depends on size and network)
- Signature verification adds minimal overhead

### Subsequent Loads
- Repositories are cached locally in `~/.duckdb/extension_repositories/`
- Loading cached extensions is instant
- Keys are pinned: no re-verification of signatures after installation

### Cache Location
Extensions are stored in: `~/.duckdb/extensions/`

To clear the cache:
```bash
rm -rf ~/.duckdb/extensions/
```

## Advanced: Custom Installation Path

By default, extensions are stored in `~/.duckdb/extensions/`. To use a custom path:

```sql
SET extension_directory = '/path/to/extensions';
INSTALL inet FROM your-domain.com;
```

## Advanced: Access Control

Repository administrators can configure access control. Users may see:

```sql
CREATE EXTENSION REPOSITORY forbidden_repo;
-- Error: Catalog Error: allow_extension_repositories is set to 'hosts_only'
```

The values of `allow_extension_repositories`:
- `'hosts'` (default): repositories named by host can be created; `WITH PREFIX` needs the opt-in below
- `'allowed'`: any repository can be created, by host or by prefix
- `'hosts_only'`: only repositories created by host are created or trusted
- `'forbidden'`: no external repositories at all

At run time the `hosts` default can be opened up to `allowed`; otherwise the setting only tightens within a session.

## For Repository Administrators

If you're setting up a repository, see:
- [docs/SETUP.md](SETUP.md) - Configuration
- [docs/SIGNING.md](SIGNING.md) - Security and signing
- [README.md](../README.md) - Quick start

## Resources

- [DuckDB Extensions Documentation](https://duckdb.org/docs/extensions/overview.html)
- [DuckDB Extension Repositories](https://duckdb.org/docs/extensions/overview.html#using-community-extensions)
- [DuckDB 2.0.1 Release Notes](https://duckdb.org/2026/11/20/announcing-duckdb-201)
