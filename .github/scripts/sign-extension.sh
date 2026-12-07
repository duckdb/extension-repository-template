#!/bin/bash
# Sign a DuckDB extension with this repository's key and place it where DuckDB looks for it:
#   scripts/sign-extension.sh <private key.pem> <extension.duckdb_extension[.wasm]> <version dir> <platform>
# <version dir> is the directory INSTALL looks in: the DuckDB version the extension was built for (v2.0.1) or, for a
# development build, its 10-character source id. Both are in the extension's own footer; the publish workflow reads
# them from there, so it never needs to be told.
#
# RESIGN=1: the input is already signed (e.g. a core or community build); its trailing 256-byte signature is replaced.
#
# The signature is what DuckDB verifies at LOAD: RSA-2048 PKCS#1 v1.5 over the SHA-256 of the concatenated SHA-256
# digests of the file's 1 MiB segments, appended to the file as its last 256 bytes. There is no detached signature
# file. The key must be RSA-2048: DuckDB rejects other sizes, and the footer has room for exactly 256 bytes.
set -euo pipefail
if [ $# -ne 4 ]; then
	echo "usage: $0 <private key.pem> <extension.duckdb_extension[.wasm]> <version dir> <platform>" >&2
	exit 1
fi
key="$1"; input="$2"; version="$3"; platform="$4"
repo_dir="$(cd "$(dirname "$0")/../.." && pwd)"
[ -f "$key" ] || { echo "private key not found: $key" >&2; exit 1; }
[ -f "$input" ] || { echo "extension not found: $input" >&2; exit 1; }
for v in "$version" "$platform"; do
	case "$v" in ''|*[!A-Za-z0-9._-]*) echo "invalid version dir or platform: '$v'" >&2; exit 1 ;; esac
done

# a WebAssembly build keeps its .duckdb_extension.wasm name and is stored uncompressed: GitHub Pages cannot set the
# Content-Encoding: br header that the core repository serves its brotli files with, and the page CDN compresses anyway
case "$input" in
	*.duckdb_extension.wasm) name="$(basename "$input" .duckdb_extension.wasm)"; wasm=1 ;;
	*.duckdb_extension) name="$(basename "$input" .duckdb_extension)"; wasm=0 ;;
	*) echo "expected a .duckdb_extension or .duckdb_extension.wasm file: $input" >&2; exit 1 ;;
esac
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT

filesize() { stat -f%z "$1" 2>/dev/null || stat -c%s "$1"; }
size=$(filesize "$input")
if [ "${RESIGN:-0}" = 1 ]; then
	[ "$size" -gt 256 ] || { echo "too small to be signed: $input" >&2; exit 1; }
	head -c $((size - 256)) "$input" > "$work/unsigned"
else
	cp "$input" "$work/unsigned"
fi

# the digest DuckDB computes: SHA-256 of each 1 MiB segment, concatenated, then SHA-256 of that
split -b 1048576 "$work/unsigned" "$work/chunk_"
: > "$work/concat"
for f in "$work"/chunk_*; do openssl dgst -binary -sha256 "$f" >> "$work/concat"; done
openssl dgst -binary -sha256 "$work/concat" > "$work/hash"
openssl pkeyutl -sign -inkey "$key" -in "$work/hash" -pkeyopt digest:sha256 -out "$work/sig"
[ "$(filesize "$work/sig")" -eq 256 ] || { echo "signature is not 256 bytes: the key must be RSA-2048" >&2; exit 1; }

# verify with the public key derived from the private one, as DuckDB will with the one in .well-known
openssl pkey -in "$key" -pubout -out "$work/pub.pem"
openssl pkeyutl -verify -pubin -inkey "$work/pub.pem" -in "$work/hash" -sigfile "$work/sig" -pkeyopt digest:sha256 > /dev/null

out_dir="$repo_dir/$version/$platform"; mkdir -p "$out_dir"
if [ "$wasm" = 1 ]; then
	cat "$work/unsigned" "$work/sig" > "$out_dir/$name.duckdb_extension.wasm"
	echo "wrote $out_dir/$name.duckdb_extension.wasm"
else
	cat "$work/unsigned" "$work/sig" > "$out_dir/$name.duckdb_extension"
	gzip -n -f -9 "$out_dir/$name.duckdb_extension"   # -n: no name or mtime, so re-signing the same file is byte-identical
	echo "wrote $out_dir/$name.duckdb_extension.gz"
fi
