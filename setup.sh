#!/usr/bin/env bash
#===============================================================================
# Pinewood Derby Race Manager — interactive setup
# Configures default paths (OS-appropriate), optionally installs Processing.
# Run from the project root: ./setup.sh
#===============================================================================

set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR" && pwd)"
PDE_FILE="$PROJECT_DIR/PWD_RaceManager04_Ver6bc.pde"
PWD_SETUP_MARKER="PWD_SETUP_LINE"

#-------------------------------------------------------------------------------
# Detect OS and suggest default paths
#-------------------------------------------------------------------------------
detect_os() {
  case "$(uname -s)" in
    Linux)
      OS="linux"
      if [ -n "$HOME" ]; then
        DEFAULT_RACE_DIR="$HOME/Race_Documents"
      else
        DEFAULT_RACE_DIR="/tmp/Race_Documents"
      fi
      ;;
    Darwin)
      OS="macos"
      DEFAULT_RACE_DIR="${HOME:-/tmp}/Documents/Race_Documents"
      ;;
    MINGW*|MSYS*|CYGWIN*)
      OS="windows"
      # Git Bash / MSYS: use Unix-style path that Java will accept
      if [ -n "$USERPROFILE" ]; then
        DEFAULT_RACE_DIR="$(cygpath -u "$USERPROFILE" 2>/dev/null || echo "$USERPROFILE" | sed 's|\\|/|g')/Documents/Race_Documents"
      else
        DEFAULT_RACE_DIR="$HOME/Documents/Race_Documents"
      fi
      ;;
    *)
      OS="unknown"
      DEFAULT_RACE_DIR="${HOME:-/tmp}/Race_Documents"
      ;;
  esac
}

# Normalize path for embedding in PDE: absolute, forward slashes, trailing slash.
# Avoids double-quote in path so the Java string is safe.
normalize_path() {
  local raw="$1"
  local normalized
  # Resolve to absolute if possible
  if [ -d "$raw" ]; then
    normalized="$(cd "$raw" && pwd)"
  else
    # Expand and resolve parent
    raw="${raw/#\~/$HOME}"
    if [ -d "$(dirname "$raw")" ]; then
      normalized="$(cd "$(dirname "$raw")" && pwd)/$(basename "$raw")"
    else
      normalized="$raw"
    fi
  fi
  # Windows (Cygwin/Git Bash): convert \ to /
  normalized="${normalized//\\/\/}"
  # Ensure trailing slash
  case "$normalized" in
    */) ;;
    *)  normalized="$normalized/" ;;
  esac
  # Reject paths with double-quote (would break Java string)
  if [[ "$normalized" == *'"'* ]]; then
    echo "ERROR: Path must not contain a double-quote character."
    exit 1
  fi
  echo "$normalized"
}

#-------------------------------------------------------------------------------
# Patch PDE with default File_Path
#-------------------------------------------------------------------------------
patch_pde_file_path() {
  local target_path="$1"
  if [ ! -f "$PDE_FILE" ]; then
    echo "Warning: PDE file not found at $PDE_FILE — skipping path patch."
    return 1
  fi
  if ! grep -q "$PWD_SETUP_MARKER" "$PDE_FILE"; then
    echo "Warning: Marker // $PWD_SETUP_MARKER not found in PDE — skipping path patch."
    return 1
  fi
  # Escape for sed: backslash and & in replacement; use | as delimiter
  local escaped
  escaped=$(printf '%s' "$target_path" | sed 's/\\/\\\\/g; s/&/\\&/g')
  local new_line="  File_Path = \"$escaped\";                 // $PWD_SETUP_MARKER"
  # sed -i.bak works on both GNU sed and macOS sed
  if sed -i.bak "s|.*// $PWD_SETUP_MARKER.*|$new_line|" "$PDE_FILE"; then
    rm -f "${PDE_FILE}.bak"
    echo "  → Patched default path in $PDE_FILE"
    return 0
  fi
  echo "Warning: Could not patch PDE. Set path manually in the sketch."
  return 1
}

#-------------------------------------------------------------------------------
# Processing: check if installed, optionally install
#-------------------------------------------------------------------------------
processing_in_path() {
  command -v processing >/dev/null 2>&1 || command -v processing-java >/dev/null 2>&1
}

install_processing_linux() {
  local install_dir="${1:-$HOME/processing}"
  local arch
  arch=$(uname -m)
  if [ "$arch" = "x86_64" ]; then
    ASSET_NAME="processing-4.5.2-linux-x64-portable.zip"
  elif [ "$arch" = "aarch64" ] || [ "$arch" = "arm64" ]; then
    ASSET_NAME="processing-4.5.2-linux-aarch64-portable.zip"
  else
    echo "Unsupported architecture: $arch. Install Processing manually from https://processing.org/download"
    return 1
  fi
  local url="https://github.com/processing/processing4/releases/download/processing-1313-4.5.2/$ASSET_NAME"
  local zip_file="$PROJECT_DIR/$ASSET_NAME"
  echo "Downloading Processing 4.5.2 ($ASSET_NAME) ..."
  if ! curl -sSL -o "$zip_file" "$url"; then
    echo "Download failed. Install manually from https://processing.org/download"
    rm -f "$zip_file"
    return 1
  fi
  echo "Extracting to $install_dir ..."
  mkdir -p "$install_dir"
  unzip -q -o "$zip_file" -d "$install_dir"
  rm -f "$zip_file"
  local app_dir
  app_dir=$(find "$install_dir" -maxdepth 1 -type d -name 'processing-*' 2>/dev/null | head -1)
  if [ -n "$app_dir" ]; then
    if [ -x "$app_dir/processing" ]; then
      echo "  → Installed to $app_dir"
      echo "  → Run: $app_dir/processing"
      echo "  To add to PATH, run: export PATH=\"$app_dir:\$PATH\" (or add to ~/.bashrc)"
    fi
  fi
  return 0
}

offer_processing_install() {
  if processing_in_path; then
    echo "Processing is already available in PATH."
    return 0
  fi
  echo ""
  read -r -p "Install Processing 4 for running the Race Manager? [Y/n] " reply
  reply=${reply:-Y}
  if [[ ! "$reply" =~ ^[Yy] ]]; then
    echo "Skipping. Install later from https://processing.org/download"
    return 0
  fi
  if [ "$OS" = "linux" ]; then
    read -r -p "Install directory [$HOME/processing]: " install_dir
    install_dir=${install_dir:-$HOME/processing}
    install_processing_linux "$install_dir"
  else
    echo "Please install Processing manually:"
    echo "  https://processing.org/download"
    if [ "$OS" = "macos" ]; then
      echo "  (Download the macOS .dmg or .zip)"
    fi
    if [ "$OS" = "windows" ]; then
      echo "  (Download the Windows installer or portable zip)"
    fi
  fi
}

#-------------------------------------------------------------------------------
# Linux: offer to add user to dialout for serial port access
#-------------------------------------------------------------------------------
offer_dialout() {
  [ "$OS" != "linux" ] && return 0
  if groups | grep -q dialout; then
    echo "Your user is already in the 'dialout' group (serial port access)."
    return 0
  fi
  echo ""
  read -r -p "Add your user to group 'dialout' for USB serial access? (requires sudo) [Y/n] " reply
  reply=${reply:-Y}
  if [[ "$reply" =~ ^[Yy] ]]; then
    if sudo usermod -aG dialout "$USER" 2>/dev/null; then
      echo "  → Added $USER to dialout. Log out and back in (or reboot) for it to take effect."
    else
      echo "  → Could not add to dialout. You can run later: sudo usermod -aG dialout $USER"
    fi
  fi
}

#-------------------------------------------------------------------------------
# Ensure sketch data directory exists
#-------------------------------------------------------------------------------
ensure_data_dir() {
  local data_dir="$PROJECT_DIR/data"
  if [ ! -d "$data_dir" ]; then
    mkdir -p "$data_dir"
    echo "  → Created $data_dir (put ArialNarrow-Bold-48.vlw, BillV_Logo.png, PPN_Table-4.csv here if missing)"
  fi
  if [ ! -f "$data_dir/PPN_Table-4.csv" ]; then
    if [ -f "$PROJECT_DIR/PPN_Table-4.csv" ]; then
      cp "$PROJECT_DIR/PPN_Table-4.csv" "$data_dir/"
      echo "  → Copied PPN_Table-4.csv into data/"
    fi
  fi
}

#-------------------------------------------------------------------------------
# Main
#-------------------------------------------------------------------------------
main() {
  echo "=============================================="
  echo "  Pinewood Derby Race Manager — Setup"
  echo "=============================================="
  echo "Project directory: $PROJECT_DIR"
  echo ""

  detect_os
  echo "Detected OS: $OS"
  echo ""

  # ----- Default path for race documents -----
  echo "Default folder for race rosters and reports (Race Manager will use this until you import a roster from elsewhere)."
  echo "Suggested for this OS: $DEFAULT_RACE_DIR"
  read -r -p "Path [Enter = use suggestion, or type path; 'skip' = keep sketch folder as default]: " path_input
  path_input="${path_input:-$DEFAULT_RACE_DIR}"
  if [[ "$path_input" =~ ^[Ss]kip$ ]]; then
    echo "Keeping sketch folder as default (no patch)."
  else
    normalized=$(normalize_path "$path_input")
    echo "Using path: $normalized"
    mkdir -p "$(dirname "$normalized")"
    if [ ! -d "$normalized" ]; then
      mkdir -p "$normalized"
      echo "  → Created $normalized"
    fi
    patch_pde_file_path "$normalized"
  fi

  ensure_data_dir

  # ----- Processing -----
  offer_processing_install

  # ----- Serial (Linux) -----
  offer_dialout

  echo ""
  echo "=============================================="
  echo "  Setup complete"
  echo "=============================================="
  echo "Next steps:"
  echo "  1. Open the Race Manager: run Processing, then File → Open → $PDE_FILE"
  echo "  2. Put roster CSV and data files in the folder you chose (or in the sketch folder)."
  echo "  3. Connect the timer via USB; in the app use Setup → Select serial port."
  echo ""
}

main "$@"
