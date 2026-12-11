#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/siyaskc/NetGit-CLI.git"
INSTALL_DIR="${NETGIT_CLI_HOME:-$HOME/.local/share/netgit-cli}"

if ! command -v git >/dev/null 2>&1; then
  echo "[NetGit] Error: git is required." >&2
  exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "[NetGit] Error: python3 is required." >&2
  exit 1
fi

if [ -d "$INSTALL_DIR/.git" ]; then
  echo "[NetGit] Updating existing installation in $INSTALL_DIR..."
  git -C "$INSTALL_DIR" checkout -q main 2>/dev/null || true
  git -C "$INSTALL_DIR" pull --ff-only origin main
else
  mkdir -p "$(dirname "$INSTALL_DIR")"
  if [ -e "$INSTALL_DIR" ]; then
    echo "[NetGit] Error: $INSTALL_DIR exists and is not a NetGit-CLI git clone." >&2
    exit 1
  fi
  echo "[NetGit] Cloning NetGit-CLI into $INSTALL_DIR..."
  git clone --depth 1 --branch main "$REPO_URL" "$INSTALL_DIR"
fi

if [ -f "$INSTALL_DIR/requirements.txt" ]; then
  echo "[NetGit] Installing dependencies from requirements.txt..."
  if python3 -m venv --system-site-packages "$INSTALL_DIR/.venv" >/dev/null 2>&1; then
    "$INSTALL_DIR/.venv/bin/python3" -m pip install -q -r "$INSTALL_DIR/requirements.txt" >/dev/null 2>&1 || \
      echo "[NetGit] Optional GUI/PDF dependencies skipped; core NetGit CLI uses standard library."
  elif python3 -m pip --version >/dev/null 2>&1; then
    python3 -m pip install -q --user -r "$INSTALL_DIR/requirements.txt" >/dev/null 2>&1 || \
      echo "[NetGit] Optional GUI/PDF dependencies skipped; core NetGit CLI uses standard library."
  fi
fi

if [ -w "/usr/local/bin" ] || { [ ! -e "/usr/local/bin" ] && [ "$(id -u)" -eq 0 ] && mkdir -p "/usr/local/bin"; }; then
  BIN_DIR="/usr/local/bin"
else
  BIN_DIR="$HOME/.local/bin"
  mkdir -p "$BIN_DIR"
fi

BIN_PATH="$BIN_DIR/netgit"
cat > "$BIN_PATH" <<EOF
#!/usr/bin/env bash
set -euo pipefail
if [ -x "$INSTALL_DIR/.venv/bin/python3" ]; then
  exec "$INSTALL_DIR/.venv/bin/python3" "$INSTALL_DIR/cli.py" "\$@"
fi
exec python3 "$INSTALL_DIR/cli.py" "\$@"
EOF
chmod +x "$BIN_PATH"

echo "[NetGit] Installed command: $BIN_PATH"
case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *) echo "[NetGit] Add $BIN_DIR to PATH, or run: $BIN_PATH" ;;
esac
echo "[NetGit] Ready. Run: netgit"
