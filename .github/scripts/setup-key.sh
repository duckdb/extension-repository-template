#!/bin/bash
# Set this repository up with its signing key:
#   .github/scripts/setup-key.sh [--repo <owner/repo>] [--url <repository_url>] [--key <existing.pem>] [--no-secret]
#
# Generates an RSA-2048 key into .keys/signing-key-<uuid>.pem (gitignored, never overwritten; --key uses an existing
# key instead), writes the public key and repository_url into .well-known/duckdb-extension-repo.json, the fingerprint
# and the prefix into index.html, and sets the key as the GitHub Actions secret EXTENSION_REPO_SIGNING_KEY with gh.
#
#   --repo   the GitHub repository (default: what `origin` points to)
#   --url    where this tree is served (default: https://<owner>.github.io/<repo>); DuckDB fetches
#            <url>/<version>/<platform>/<name>.duckdb_extension.gz and <url>/.well-known/duckdb-extension-repo.json
#   --key    an existing RSA-2048 private key to use instead of generating one
#   --no-secret  do not set the secret (paste the key as EXTENSION_REPO_SIGNING_KEY in the repository settings)
#
# Back the key file up: DuckDB pins the public key when a user creates the repository, so a lost key means every user
# re-creates it. Then commit .well-known and index.html.
set -euo pipefail
repo_dir="$(cd "$(dirname "$0")/../.." && pwd)"
repo=""; url=""; key=""; secret=1
while [ $# -gt 0 ]; do
	case "$1" in
		--repo) repo="$2"; shift 2 ;;
		--url) url="$2"; shift 2 ;;
		--key) key="$2"; shift 2 ;;
		--no-secret) secret=0; shift ;;
		-h|--help) sed -n '2,17p' "$0"; exit 0 ;;
		*) echo "unknown argument: $1" >&2; sed -n '2,3p' "$0" >&2; exit 1 ;;
	esac
done

if [ -z "$repo" ]; then
	repo="$(git -C "$repo_dir" remote get-url origin 2>/dev/null | sed -E 's#^(git@github\.com:|https://github\.com/)##; s#\.git$##' || true)"
	[ -n "$repo" ] || { echo "no origin remote: pass --repo owner/repo" >&2; exit 1; }
fi
case "$repo" in */*) ;; *) echo "repo must be owner/name: $repo" >&2; exit 1 ;; esac
case "$repo" in *[!A-Za-z0-9._/-]*) echo "invalid repo: $repo" >&2; exit 1 ;; esac
[ -n "$url" ] || url="https://${repo%%/*}.github.io/${repo#*/}"
case "$url" in https://*) ;; *) echo "url must be https://...: $url" >&2; exit 1 ;; esac
url="${url%/}"

if [ -n "$key" ]; then
	[ -f "$key" ] || { echo "key not found: $key" >&2; exit 1; }
	echo "using existing key $key"
else
	mkdir -p "$repo_dir/.keys"
	uuid="$(uuidgen 2>/dev/null || python3 -c 'import uuid; print(uuid.uuid4())')"
	key="$repo_dir/.keys/signing-key-$(echo "$uuid" | tr 'A-Z' 'a-z').pem"
	[ ! -e "$key" ] || { echo "already exists: $key" >&2; exit 1; }
	(umask 077; openssl genrsa -out "$key" 2048 2>/dev/null)
	echo "generated $key"
fi
git -C "$repo_dir" check-ignore -q "$key" 2>/dev/null || echo "warning: $key is not gitignored" >&2
bits=$(openssl pkey -in "$key" -noout -text 2>/dev/null | sed -n 's/.*Private-Key: (\([0-9]*\) bit.*/\1/p')
[ "$bits" = 2048 ] || { echo "the key must be RSA-2048, this one is ${bits:-not RSA} bit" >&2; exit 1; }

pub="$(openssl pkey -in "$key" -pubout)"
fingerprint="sha256:$(openssl pkey -in "$key" -pubout -outform DER | openssl dgst -sha256 | awk '{print $NF}')"

python3 - "$repo_dir/.well-known/duckdb-extension-repo.json" "$url" "$pub" <<'PY'
import json, sys
path, url, pub = sys.argv[1:]
with open(path, "w") as f:
    json.dump({"version": 1, "repository_url": url, "signature_keys": [pub]}, f, indent=2)
    f.write("\n")
PY
echo "wrote .well-known/duckdb-extension-repo.json (repository_url $url)"

# the host-side pointer, for a domain or <user>.github.io site to serve at /.well-known/: only says where the repository is
if [ -d "$repo_dir/.host" ]; then
	python3 - "$repo_dir/.host/duckdb-extension-repo.json" "$url" <<'PY'
import json, sys
path, url = sys.argv[1:]
comment = ("Serve this file at https://<your host>/.well-known/duckdb-extension-repo.json. DuckDB reads it for "
           "`CREATE EXTENSION REPOSITORY <your host>`: it says that this host's extension repository is at " + url +
           ", whose own .well-known file names the signing keys. Only 'version' and 'repository_url' are read; "
           "this comment is not. Format: https://duckdb.org/docs/stable/extensions/extension_repositories")
with open(path, "w") as f:
    json.dump({"$comment": comment, "version": 1, "repository_url": url}, f, indent=2)
    f.write("\n")
PY
	echo "wrote .host/duckdb-extension-repo.json (to copy to https://<your host>/.well-known/, see .host/README.md)"
fi

index="$repo_dir/index.html"
if grep -q '<!-- fingerprint -->' "$index"; then
	python3 - "$index" "$fingerprint" "$url" "$repo" <<'PY'
import re, sys
path, fp, url, repo = sys.argv[1:]
s = open(path).read()
def fill(tag, value):
    global s
    s = re.sub(r'(<!-- %s -->).*?(<!-- /%s -->)' % (tag, tag), lambda m: m.group(1) + value + m.group(2), s, flags=re.S)
fill("fingerprint", fp)
fill("repository_url", url)
fill("github", "https://github.com/" + repo)
fill("github_name", repo)
open(path, "w").write(s)
PY
	echo "wrote fingerprint, prefix and repository link into index.html"
fi

if [ "$secret" = 1 ]; then
	command -v gh >/dev/null || { echo "gh not found: set EXTENSION_REPO_SIGNING_KEY by hand in $repo's settings, or pass --no-secret" >&2; exit 1; }
	gh secret set EXTENSION_REPO_SIGNING_KEY -R "$repo" < "$key"
	echo "set secret EXTENSION_REPO_SIGNING_KEY on $repo"
fi

echo
echo "repository:   $repo"
echo "prefix:       $url"
echo "fingerprint:  $fingerprint   (what CREATE EXTENSION REPOSITORY prints)"
echo "private key:  $key   <- back this up; it is gitignored"
echo "next:         git add .well-known .host index.html && git commit"
