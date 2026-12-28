#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${1:-$ROOT_DIR/site}"
REPO_URL="${REPO_URL:-https://lanceofwhichwedream.github.io/callback-repo/aarch64}"

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR/aarch64"

if compgen -G "$ROOT_DIR/rpms/aarch64/*.rpm" >/dev/null; then
    cp -f "$ROOT_DIR/rpms/aarch64/"*.rpm "$OUT_DIR/aarch64/"
fi

# Optionally fetch latest *.aarch64.rpm release assets from sources.txt if curl + python3 exist
if [[ "${FETCH_RELEASES:-0}" == "1" && -f "$ROOT_DIR/sources.txt" ]]; then
    while IFS= read -r repo; do
        repo="${repo%%#*}"
        repo="$(echo "$repo" | xargs)"
        [[ -z "$repo" ]] && continue
        echo "Checking latest GitHub Release for $repo..."
        AUTH_HEADER=()
        if [[ -n "${GITHUB_TOKEN:-}" ]]; then
            AUTH_HEADER=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
        fi
        JSON="$(curl -fsSL "${AUTH_HEADER[@]}" -H "Accept: application/vnd.github+json" "https://api.github.com/repos/${repo}/releases/latest" 2>/dev/null || true)"
        [[ -z "$JSON" ]] && continue
        python3 - "$JSON" "$OUT_DIR/aarch64" <<'PY'
import json, os, sys, urllib.request
data = json.loads(sys.argv[1])
out_dir = sys.argv[2]
token = os.environ.get("GITHUB_TOKEN", "")
for asset in data.get("assets", []):
    name = asset.get("name", "")
    if not name.endswith(".aarch64.rpm"):
        continue
    url = asset["browser_download_url"]
    dest = os.path.join(out_dir, name)
    print(f"  Downloading {name}")
    req = urllib.request.Request(url, headers={"User-Agent": "callback-repo"})
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    with urllib.request.urlopen(req) as resp, open(dest, "wb") as f:
        f.write(resp.read())
PY
    done < "$ROOT_DIR/sources.txt"
fi

echo "Generating RPM repodata with createrepo_c..."
createrepo_c --compatibility "$OUT_DIR/aarch64"

# Optional GPG signing if GPG_KEY_ID is set
if [[ -n "${GPG_KEY_ID:-}" ]]; then
    gpg --batch --yes --detach-sign --armor -u "$GPG_KEY_ID" "$OUT_DIR/aarch64/repodata/repomd.xml"
    gpg --batch --yes --armor --export "$GPG_KEY_ID" > "$OUT_DIR/RPM-GPG-KEY-callback"
fi

# Generate clean landing page with package list & ssu/pkcon install commands
python3 - "$OUT_DIR" "$REPO_URL" <<'PY'
import glob, html, os, subprocess, sys

out_dir = sys.argv[1]
repo_url = sys.argv[2].rstrip("/")
rpms = sorted(glob.glob(os.path.join(out_dir, "aarch64", "*.rpm")))

rows = []
for path in rpms:
    fname = os.path.basename(path)
    size_mb = os.path.getsize(path) / (1024 * 1024)
    try:
        meta = subprocess.check_output(
            ["rpm", "-qp", "--qf", "%{NAME}\t%{VERSION}-%{RELEASE}\t%{SUMMARY}", path],
            text=True,
            stderr=subprocess.DEVNULL,
        ).split("\t")
        name, ver, summary = meta[0], meta[1], meta[2]
    except Exception:
        name, ver, summary = fname, "", ""
    rows.append(
        f"<tr><td><code>{html.escape(name)}</code></td>"
        f"<td>{html.escape(ver)}</td>"
        f"<td>{html.escape(summary)}</td>"
        f"<td><a href=\"aarch64/{html.escape(fname)}\">{size_mb:.2f} MB</a></td></tr>"
    )

page = f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>Callback 8020 Sailfish OS RPM Repository</title>
  <style>
    body {{ font-family: system-ui, -apple-system, sans-serif; max-width: 900px; margin: 2rem auto; padding: 0 1rem; line-height: 1.5; color: #1b1f23; }}
    pre {{ background: #f6f8fa; padding: 0.9rem 1rem; border-radius: 6px; overflow-x: auto; }}
    table {{ border-collapse: collapse; width: 100%; margin-top: 1rem; }}
    th, td {{ text-align: left; padding: 0.55rem 0.65rem; border-bottom: 1px solid #e1e4e8; vertical-align: top; }}
    th {{ background: #f6f8fa; }}
    code {{ background: #f0f3f6; padding: 0.1rem 0.3rem; border-radius: 4px; }}
  </style>
</head>
<body>
  <h1>Callback 8020 Sailfish OS RPM Repository (<code>aarch64</code>)</h1>
  <p>Native Sailfish OS 5.x packages for the Commodore Callback 8020.</p>

  <h2>Add Repository on Sailfish OS</h2>
  <pre>devel-su sh -c 'ssu ar callback {html.escape(repo_url)} &amp;&amp; ssu ur &amp;&amp; pkcon refresh'</pre>

  <h2>Install or Update Packages</h2>
  <pre>devel-su sh -c 'pkcon install harbour-callbacksms harbour-callbackimmich harbour-dailydeck callback-vowifid'</pre>
  <pre>devel-su sh -c 'pkcon refresh &amp;&amp; pkcon update'</pre>

  <h2>Available Packages</h2>
  <table>
    <thead><tr><th>Package</th><th>Version</th><th>Summary</th><th>Download</th></tr></thead>
    <tbody>
      {"".join(rows)}
    </tbody>
  </table>
</body>
</html>
"""

with open(os.path.join(out_dir, "index.html"), "w") as f:
    f.write(page)
PY

echo "Repository built at $OUT_DIR"
