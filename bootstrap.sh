set -euo pipefail #outdated..

HOST_SHORT="$(scutil --get LocalHostName 2>/dev/null || hostname -s)"
echo "Running on host: ${HOST_SHORT}"

SCRIPT_NAME="recover_orin.py"
SCRIPT_URL="https://raw.githubusercontent.com/stephenmartinez777/recover_orin/main/recover_orin.py"
DESKTOP_PATH="$HOME/Desktop"

VENV_DIR="${HOME}/.recover_orin_venv"
PYTHON_BIN="python3"  

python_ok() { "$PYTHON_BIN" - <<'PY'
import sys; sys.exit(0 if sys.version_info >= (3,8) else 1)
PY
}
pyserial_ok() { "$PYTHON_BIN" - <<'PY' >/dev/null 2>&1
import pkg_resources
from pkg_resources import parse_version
try:
    v = pkg_resources.get_distribution('pyserial').version
    raise SystemExit(0 if parse_version(v) >= parse_version('3.5') else 1)
except Exception:
    raise SystemExit(1)
PY
}

ensure_homebrew() {
  if ! command -v brew >/dev/null 2>&1; then
    echo "Installing Homebrew…"
    export NONINTERACTIVE=1
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi

  local BREW_BIN=""
  if [ -x "/opt/homebrew/bin/brew" ]; then BREW_BIN="/opt/homebrew/bin/brew";
  elif [ -x "/usr/local/bin/brew" ]; then BREW_BIN="/usr/local/bin/brew";
  else BREW_BIN="$(command -v brew || true)"; fi

  if [ -z "$BREW_BIN" ]; then echo "ERROR: brew not found after install."; exit 1; fi
  eval "$("$BREW_BIN" shellenv)"

  local LINE="eval \"\$($(command -v brew) shellenv)\"  # added by setup on ${HOST_SHORT}"
  for rc in "$HOME/.zprofile" "$HOME/.bash_profile"; do
    if [ -f "$rc" ]; then
      grep -Fq "brew shellenv" "$rc" || echo "$LINE" >> "$rc"
    else
      echo "$LINE" > "$rc"
    fi
  done
}

ensure_python() {
  if command -v python3 >/dev/null 2>&1 && python3 - <<'PY'
import sys; sys.exit(0 if sys.version_info >= (3,8) else 1)
PY
  then
    echo "Python 3.8+ found."
  else
    ensure_homebrew
    echo "Installing Python via Homebrew…"
    brew install python
  fi
}

ensure_venv() {
  if [ ! -d "$VENV_DIR" ]; then
    echo "Creating virtual environment at $VENV_DIR"
    ensure_python
    python3 -m venv "$VENV_DIR"
  fi
  PYTHON_BIN="$VENV_DIR/bin/python"

  "$PYTHON_BIN" -m pip --version >/dev/null 2>&1 || "$PYTHON_BIN" -m ensurepip --upgrade
  "$PYTHON_BIN" -m pip install --upgrade pip setuptools wheel
}

ensure_venv

if pyserial_ok; then
  echo "pyserial 3.5+ already installed (venv)."
else
  echo "Installing/Updating pyserial>=3.5 in venv"
  "$PYTHON_BIN" -m pip install "pyserial>=3.5"
fi

if [ -f "$DESKTOP_PATH/$SCRIPT_NAME" ]; then
  echo "$SCRIPT_NAME found on Desktop. Running"
else
  echo "$SCRIPT_NAME not found on Desktop. Downloading"
  curl -fsSL -o "$DESKTOP_PATH/$SCRIPT_NAME" "$SCRIPT_URL"
  chmod +x "$DESKTOP_PATH/$SCRIPT_NAME"
fi

exec "$PYTHON_BIN" "$DESKTOP_PATH/$SCRIPT_NAME"