#!/usr/bin/env bash
set -euo pipefail

# Build TerraMaster TOS 7 dual-arch Docker packages for lfy-vaultwarden.
# Produces:
#   dist/lfy-vaultwarden-x86_64.tar.gz
#   dist/lfy-vaultwarden-aarch64.tar.gz
# Works on Linux, macOS, and Windows Git Bash.

APP_ID="lfy-vaultwarden"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

SRC_DIR="src"
DIST_DIR="dist"
REQUIRED_FILES=(
  "config.ini"
  "${APP_ID}.lang"
  "${APP_ID}.svg"
  "docker-compose.yml"
)

for f in "${REQUIRED_FILES[@]}"; do
  if [[ ! -f "${SRC_DIR}/${f}" ]]; then
    echo "ERROR: Missing required source file: ${SRC_DIR}/${f}" >&2
    exit 1
  fi
done

mkdir -p "$DIST_DIR"

# Detect a working Python 3 executable (handles WindowsApps stub on Windows).
PYTHON=""
for candidate in python3 python; do
  if command -v "$candidate" >/dev/null 2>&1; then
    if "$candidate" -c 'import sys; raise SystemExit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1; then
      PYTHON="$candidate"
      break
    fi
  fi
done

if [[ -n "$PYTHON" ]]; then
  "$PYTHON" - "$APP_ID" "$SRC_DIR" "$DIST_DIR" <<'PYEOF'
import gzip
import io
import json
import os
import re
import sys
import tarfile

app_id, src_dir, dist_dir = sys.argv[1], sys.argv[2], sys.argv[3]
file_order = [
    "config.ini",
    f"{app_id}.lang",
    f"{app_id}.svg",
    "docker-compose.yml",
]

def read_normalized_utf8(path: str) -> bytes:
    with open(path, "rb") as fh:
        raw = fh.read()
    # Strip UTF-8 BOM if present
    if raw.startswith(b"\xef\xbb\xbf"):
        raw = raw[3:]
    # Validate strict UTF-8
    text = raw.decode("utf-8")
    # Normalize CRLF and stray CR to pure LF
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    return text.encode("utf-8")

def set_platform_in_config(config_bytes: bytes, arch: str) -> bytes:
    text = config_bytes.decode("utf-8")
    parsed = json.loads(text)
    if not isinstance(parsed, dict) or "platform" not in parsed:
        raise ValueError("config.ini must be a JSON object containing 'platform'")
    updated_text, count = re.subn(
        r'("platform"\s*:\s*")[^"]*(")',
        rf"\g<1>{arch}\g<2>",
        text,
        count=1,
    )
    if count != 1:
        parsed["platform"] = arch
        updated_text = json.dumps(parsed, indent=2, ensure_ascii=False) + "\n"
    else:
        verified = json.loads(updated_text)
        expected = dict(parsed)
        expected["platform"] = arch
        if verified != expected:
            parsed["platform"] = arch
            updated_text = json.dumps(parsed, indent=2, ensure_ascii=False) + "\n"
    return updated_text.encode("utf-8")

normalized = {}
mtimes = {}
for name in file_order:
    path = os.path.join(src_dir, name)
    normalized[name] = read_normalized_utf8(path)
    mtimes[name] = int(os.path.getmtime(path))

max_mtime = int(os.environ.get("SOURCE_DATE_EPOCH", str(max(mtimes.values()))))

for arch in ("x86_64", "aarch64"):
    out_path = os.path.join(dist_dir, f"{app_id}-{arch}.tar.gz")
    tmp_path = out_path + ".tmp"
    arch_config = set_platform_in_config(normalized["config.ini"], arch)

    with open(tmp_path, "wb") as raw_fh:
        with gzip.GzipFile(filename="", mode="wb", fileobj=raw_fh, mtime=max_mtime) as gz_fh:
            with tarfile.open(fileobj=gz_fh, mode="w", format=tarfile.USTAR_FORMAT) as tf:
                for name in file_order:
                    data = arch_config if name == "config.ini" else normalized[name]
                    info = tarfile.TarInfo(name=name)
                    info.size = len(data)
                    info.mode = 0o644
                    info.uid = 0
                    info.gid = 0
                    info.uname = ""
                    info.gname = ""
                    info.type = tarfile.REGTYPE
                    info.mtime = int(os.environ.get("SOURCE_DATE_EPOCH", str(mtimes[name])))
                    tf.addfile(info, io.BytesIO(data))

    os.replace(tmp_path, out_path)

    # Self-verify generated archive
    with tarfile.open(out_path, "r:gz") as tf:
        members = tf.getmembers()
        names = [m.name for m in members]
        if names != file_order:
            raise RuntimeError(f"Unexpected archive members in {out_path}: {names}")
        for m in members:
            if not m.isfile() or (m.mode & 0o777) != 0o644:
                raise RuntimeError(f"Invalid member metadata in {out_path}: {m.name} mode={oct(m.mode)}")
            content = tf.extractfile(m).read()
            if content.startswith(b"\xef\xbb\xbf") or b"\r" in content:
                raise RuntimeError(f"BOM or CR detected in {out_path}:{m.name}")
            content.decode("utf-8")
        cfg = json.loads(tf.extractfile("config.ini").read().decode("utf-8"))
        if cfg.get("platform") != arch:
            raise RuntimeError(f"Platform mismatch in {out_path}: {cfg.get('platform')}")

    print(f"Built {out_path} ({os.path.getsize(out_path)} bytes, platform={arch})")
PYEOF
else
  # Portable POSIX fallback when Python 3 is unavailable
  echo "WARNING: Python 3 not found; using portable shell/tar fallback." >&2
  WORK_DIR="$(mktemp -d)"
  trap 'rm -rf "$WORK_DIR"' EXIT

  strip_bom_and_crlf() {
    local src="$1"
    local dst="$2"
    # Strip optional UTF-8 BOM from first line and remove CR characters
    awk 'NR==1 { sub(/^\xef\xbb\xbf/, "") } { gsub(/\r/, ""); print }' "$src" > "$dst"
    chmod 0644 "$dst"
  }

  for arch in x86_64 aarch64; do
    STAGE="${WORK_DIR}/${arch}"
    mkdir -p "$STAGE"
    for f in "${REQUIRED_FILES[@]}"; do
      strip_bom_and_crlf "${SRC_DIR}/${f}" "${STAGE}/${f}"
    done

    if command -v jq >/dev/null 2>&1; then
      jq --arg arch "$arch" '.platform = $arch' "${STAGE}/config.ini" > "${STAGE}/config.ini.tmp"
      mv "${STAGE}/config.ini.tmp" "${STAGE}/config.ini"
      strip_bom_and_crlf "${STAGE}/config.ini" "${STAGE}/config.ini.clean"
      mv "${STAGE}/config.ini.clean" "${STAGE}/config.ini"
    else
      sed -E "s/(\"platform\"[[:space:]]*:[[:space:]]*\")[^\"]*(\")/\1${arch}\2/" \
        "${STAGE}/config.ini" > "${STAGE}/config.ini.tmp"
      mv "${STAGE}/config.ini.tmp" "${STAGE}/config.ini"
      chmod 0644 "${STAGE}/config.ini"
    fi

    OUT_FILE="${SCRIPT_DIR}/${DIST_DIR}/${APP_ID}-${arch}.tar.gz"
    (
      cd "$STAGE"
      COPYFILE_DISABLE=1 tar -czf "$OUT_FILE" \
        "config.ini" \
        "${APP_ID}.lang" \
        "${APP_ID}.svg" \
        "docker-compose.yml"
    )
    echo "Built ${DIST_DIR}/${APP_ID}-${arch}.tar.gz (platform=${arch})"
  done
fi
