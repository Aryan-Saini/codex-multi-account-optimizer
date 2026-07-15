#!/usr/bin/env bash
# Idempotent installer / sync for cdx + cdx-optimizer.
# Copies both scripts from this repo into ~/bin and sets up ~/.cdx.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/bin"
CDX_HOME="$HOME/.cdx"

mkdir -p "$BIN_DIR" "$CDX_HOME/accounts"

for script in cdx cdx-optimizer; do
    src="$REPO_DIR/$script"
    dst="$BIN_DIR/$script"
    [[ -f "$src" ]] || { echo "missing $src" >&2; exit 1; }
    # Replace symlinks with real files so the repo stays the single source of truth.
    [[ -L "$dst" ]] && rm "$dst"
    cp "$src" "$dst"
    chmod +x "$dst"
    echo "installed $dst"
done

if [[ ! -f "$CDX_HOME/config.json" ]]; then
    cat > "$CDX_HOME/config.json" <<'EOF'
{
  "expiring_credit_days": 7,
  "auto_redeem": "prompt",
  "min_headroom_percent": 2,
  "cache_seconds": 45
}
EOF
    echo "created $CDX_HOME/config.json (defaults)"
fi

case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *) echo "note: add $BIN_DIR to your PATH" ;;
esac

echo "done. Run 'cdx add' to store an account, 'cdx rank' to see status."
