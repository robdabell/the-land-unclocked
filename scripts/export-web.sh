#!/usr/bin/env bash
# Export Stage 1 single-threaded HTML5 build into site/play/ (Pages-ready).
# Pre-gzips wasm/js so uploads stay under Cloudflare Pages per-file limits.
# site/_worker.js decompresses those payloads at the edge.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
command -v godot >/dev/null || { echo "godot not on PATH"; exit 1; }
mkdir -p site/play
godot --headless --import --quit || true
godot --headless --export-release "Web" "site/play/index.html"
tmpdir="$(mktemp -d)"
gzip -9 -n -c site/play/index.wasm > "$tmpdir/index.wasm"
gzip -9 -n -c site/play/index.js > "$tmpdir/index.js"
mv "$tmpdir/index.wasm" site/play/index.wasm
mv "$tmpdir/index.js" site/play/index.js
rmdir "$tmpdir"
rm -f site/play/*.import
echo "Exported + gzip-precompressed site/play (served via site/_worker.js)."
ls -lh site/play/index.html site/play/index.js site/play/index.wasm site/play/index.pck
