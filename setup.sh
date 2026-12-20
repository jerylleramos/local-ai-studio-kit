#!/usr/bin/env bash
# Local AI setup for macOS and Linux (Ollama + OpenCode, 100% local by default).
# Run:  bash setup.sh            Options: --dry-run  --self-test  --yes
# Non-interactive answers (optional): VRAM=8 WORKSPACE=~/AI-Studio ADDONS=video,data,google,metricool bash setup.sh --yes
set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY=0; SELFTEST=0; YES=0
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;; --self-test) SELFTEST=1 ;; --yes|-y) YES=1 ;;
    *) echo "Unknown option: $a"; exit 2 ;;
  esac
done

# ---------- model plan: GPU memory in GB -> "model ctx mcp_ctx" ----------
model_plan() {
  local gb=$1
  if   [ "$gb" -ge 24 ]; then echo "qwen3.5:27b 32768 65536"
  elif [ "$gb" -ge 12 ]; then echo "qwen3.5:9b 65536 65536"
  elif [ "$gb" -ge 6 ];  then echo "qwen3.5:9b 32768 65536"
  else                        echo "qwen3.5:4b 32768 65536"; fi
}

if [ "$SELFTEST" = 1 ]; then
  fail=0
  for c in "0 qwen3.5:4b" "4 qwen3.5:4b" "6 qwen3.5:9b" "8 qwen3.5:9b" "12 qwen3.5:9b" "16 qwen3.5:9b" "24 qwen3.5:27b" "48 qwen3.5:27b"; do
    set -- $c; got=$(model_plan "$1" | cut -d' ' -f1)
    [ "$got" = "$2" ] || { echo "FAIL vram=$1 got $got"; fail=$((fail+1)); }
  done
  [ "$(model_plan 8 | cut -d' ' -f2)" = 32768 ] && [ "$(model_plan 16 | cut -d' ' -f2)" = 65536 ] || { echo "FAIL context sizes"; fail=$((fail+1)); }
  [ -f "$KIT_DIR/templates/opencode.template.json" ] || { echo "FAIL templates missing"; fail=$((fail+1)); }
  [ -f "$KIT_DIR/templates/finance/AGENTS.md" ] || { echo "FAIL finance template missing"; fail=$((fail+1)); }
  [ "$fail" = 0 ] && { echo "Self-test passed"; exit 0; } || { echo "$fail self-test failure(s)"; exit 1; }
fi

# ---------- helpers ----------
ask() { # ask "question" default
  if [ "$YES" = 1 ]; then echo "$2"; return; fi
  local r; read -r -p "$1 [$2] " r </dev/tty || true; echo "${r:-$2}"
}
ask_yn() { case "$(ask "$1 (y/n)" "$2")" in [yY]*) return 0 ;; *) return 1 ;; esac; }
step() { printf '\n==> %s\n' "$1"; }
run() { # run "description" command...
  local what=$1; shift
  if [ "$DRY" = 1 ]; then echo "   [dry run] $what"; return 0; fi
  echo "   $what"; "$@"
}
has() { command -v "$1" >/dev/null 2>&1; }
write_new() { # never overwrite: existing file gets a .suggested copy
  local path=$1 src=$2 target=$1
  if [ -e "$path" ]; then target="$path.suggested"; echo "   $path exists, writing $target instead (compare and merge by hand)"; fi
  run "write $target" bash -c 'mkdir -p "$(dirname "$1")" && cat "$2" > "$1"' _ "$target" "$src"
}

OS=$(uname -s)
case "$OS" in Darwin|Linux) ;; *) echo "This script is for macOS and Linux. On Windows use setup.ps1."; exit 1 ;; esac

# ---------- 1. questions ----------
echo "Local AI setup: Ollama + OpenCode, everything runs on this computer."
[ "$DRY" = 1 ] && echo "DRY RUN: nothing will be installed or changed."

if [ -z "${VRAM:-}" ]; then
  detected=0
  if has nvidia-smi; then
    mb=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | head -1 | tr -d ' ')
    [ -n "$mb" ] && detected=$(( (mb + 512) / 1024 ))
  elif [ "$OS" = Darwin ] && [ "$(uname -m)" = arm64 ]; then
    # Apple Silicon shares memory with the GPU; Ollama can use about two thirds of it.
    detected=$(( $(sysctl -n hw.memsize) / 1024 / 1024 / 1024 * 2 / 3 ))
  fi
  VRAM=$(ask "GPU memory in GB (0 = no GPU or unsure)" "$detected")
fi
read -r MODEL CTX MCP_CTX <<< "$(model_plan "$VRAM")"
WORKSPACE=${WORKSPACE:-$(ask "Workspace folder" "$HOME/AI-Studio")}
WORKSPACE=${WORKSPACE/#\~/$HOME}

if [ -z "${ADDONS+x}" ]; then
  ADDONS=""
  ask_yn "Add video tools (ffmpeg + HyperFrames)?" n && ADDONS="$ADDONS,video"
  ask_yn "Add data analysis template?" y && ADDONS="$ADDONS,data"
  ask_yn "Add personal finance folder (statements, bills, spending; Python data tools)?" n && ADDONS="$ADDONS,finance"
  ask_yn "Add Google Docs/Sheets/Drive (needs a free Google Cloud OAuth client)?" n && ADDONS="$ADDONS,google"
  ask_yn "Add Metricool (needs a Metricool account)?" n && ADDONS="$ADDONS,metricool"
fi
want() { case ",$ADDONS," in *",$1,"*) return 0 ;; *) return 1 ;; esac; }

echo
echo "Model: $MODEL with $CTX context ($MCP_CTX for MCP tools)"
echo "Workspace: $WORKSPACE"
echo "Add-ons: ${ADDONS#,}"
ask_yn "Continue?" y || { echo "Stopped, nothing changed."; exit 0; }

# ---------- 2. tools ----------
step "Tools"
if has ollama; then echo "   Ollama already installed"
elif [ "$OS" = Darwin ]; then
  if has brew; then run "install Ollama (brew)" brew install ollama
  else echo "   Install Ollama from https://ollama.com/download (or install Homebrew), then run this again."; exit 1; fi
else
  echo "   Ollama's official Linux installer will be downloaded to a temp file so you can read it first."
  if ask_yn "Download and run https://ollama.com/install.sh (uses sudo)?" n; then
    tmp=$(mktemp)
    run "download installer" curl -fsSL https://ollama.com/install.sh -o "$tmp"
    run "run installer" sh "$tmp"; rm -f "$tmp"
  else echo "   Skipped. See https://ollama.com/download/linux"; exit 1; fi
fi
if has node; then echo "   Node.js $(node -v) already installed"
elif [ "$OS" = Darwin ] && has brew; then run "install Node.js (brew)" brew install node
else echo "   Install Node.js 20 or newer (https://nodejs.org or your package manager), then run this again."; exit 1; fi
if has opencode; then echo "   OpenCode already installed"
else run "install OpenCode (npm opencode-ai)" npm install -g opencode-ai || { echo "   npm needs permission: see https://docs.npmjs.com/resolving-eacces-permissions-errors-when-installing-packages-globally"; exit 1; }; fi
if want video; then
  if has ffmpeg; then echo "   ffmpeg already installed"
  elif has brew; then run "install ffmpeg (brew)" brew install ffmpeg
  else echo "   Install ffmpeg with your package manager (e.g. sudo apt install ffmpeg)."; fi
  has hyperframes && echo "   HyperFrames already installed" || run "install HyperFrames (npm hyperframes)" npm install -g hyperframes
fi
if want finance; then
  if has python3; then run "install Python data tools for your user (pandas, openpyxl, pdfplumber, matplotlib)" python3 -m pip install --user pandas openpyxl pdfplumber matplotlib || echo "   pip refused (common on Linux). Use: sudo apt install python3-pandas python3-openpyxl python3-matplotlib, or pipx/venv; pdfplumber via pip in a venv."
  else echo "   Install Python 3 (brew install python, or your package manager), then: python3 -m pip install --user pandas openpyxl pdfplumber matplotlib"; fi
fi
if want google && ! has uvx; then
  if has brew; then run "install uv (brew)" brew install uv
  else echo "   Install uv (runs the Google MCP server): https://docs.astral.sh/uv/getting-started/installation/"; fi
fi

# ---------- 3. privacy settings ----------
step "Privacy settings"
# Ollama listens on 127.0.0.1 only by default on macOS and Linux. Context size is baked into the
# local-agent models below, so these are extras: no cloud, smaller memory use, telemetry opt-outs.
PROFILE_FILE="$HOME/.profile"; [ "$OS" = Darwin ] && PROFILE_FILE="$HOME/.zprofile"
EXPORTS="export OPENCODE_DISABLE_MODELS_FETCH=1 DO_NOT_TRACK=1"
want video && EXPORTS="$EXPORTS HYPERFRAMES_NO_TELEMETRY=1 HYPERFRAMES_NO_UPDATE_CHECK=1 HYPERFRAMES_SKIP_SKILLS=1"
if ! grep -qs "OPENCODE_DISABLE_MODELS_FETCH" "$PROFILE_FILE"; then
  run "add telemetry opt-outs to $PROFILE_FILE" bash -c 'printf "\n# local AI privacy\n%s\n" "$1" >> "$2"' _ "$EXPORTS" "$PROFILE_FILE"
fi
OLLAMA_VARS="OLLAMA_HOST=127.0.0.1:11434 OLLAMA_NO_CLOUD=1 OLLAMA_KEEP_ALIVE=5m OLLAMA_FLASH_ATTENTION=1 OLLAMA_KV_CACHE_TYPE=q8_0"
if [ "$OS" = Linux ] && [ -d /etc/systemd/system ] && systemctl list-unit-files ollama.service >/dev/null 2>&1; then
  if ask_yn "Write Ollama privacy settings to its systemd service (uses sudo)?" y; then
    conf="[Service]"; for v in $OLLAMA_VARS; do conf="$conf
Environment=\"$v\""; done
    run "write /etc/systemd/system/ollama.service.d/privacy.conf" sudo bash -c 'mkdir -p /etc/systemd/system/ollama.service.d && printf "%s\n" "$1" > /etc/systemd/system/ollama.service.d/privacy.conf && systemctl daemon-reload && systemctl restart ollama' _ "$conf"
  fi
elif [ "$OS" = Darwin ]; then
  for v in $OLLAMA_VARS; do run "launchctl setenv ${v%%=*}" launchctl setenv "${v%%=*}" "${v#*=}"; done
  echo "   (launchctl settings last until restart; re-run this script after a restart, or ignore: the defaults are already local)"
fi

# ---------- 4. workspace and config ----------
step "Workspace and config"
for d in context data-inbox reports scripts video-projects; do [ -d "$WORKSPACE/$d" ] || run "create $WORKSPACE/$d" mkdir -p "$WORKSPACE/$d"; done
T="$KIT_DIR/templates"
write_new "$WORKSPACE/AGENTS.md" "$T/AGENTS.md"
write_new "$WORKSPACE/context/coding-context.md" "$T/coding-context.md"
want video && write_new "$WORKSPACE/context/video-and-reels-workflow.md" "$T/video-and-reels-workflow.md"
if want finance; then
  for d in statements reports scripts; do [ -d "$WORKSPACE/finance/$d" ] || run "create $WORKSPACE/finance/$d" mkdir -p "$WORKSPACE/finance/$d"; done
  for f in AGENTS.md ledger.csv assets.csv; do write_new "$WORKSPACE/finance/$f" "$T/finance/$f"; done
fi
want data && write_new "$WORKSPACE/context/data-analysis-preferences.md" "$T/data-analysis-preferences.md"

SECRET="$HOME/.google_workspace_mcp/client_secret.json"
G=false; want google && G=true; M=false; want metricool && M=true
RENDERED=$(mktemp)
sed -e "s|{{BASE_MODEL}}|$MODEL|g" -e "s|{{CTX}}|$CTX|g" -e "s|{{MCP_CTX}}|$MCP_CTX|g" \
    -e "s|{{GOOGLE_SECRET_PATH}}|$SECRET|g" -e "s|{{GOOGLE_ENABLED}}|$G|g" -e "s|{{METRICOOL_ENABLED}}|$M|g" \
    "$T/opencode.template.json" > "$RENDERED"
if has node; then node -e 'JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"))' "$RENDERED" || { echo "Template produced invalid JSON"; exit 1; }; fi
write_new "$HOME/.config/opencode/opencode.json" "$RENDERED"
[ -n "${KEEP_RENDERED:-}" ] && cp "$RENDERED" "$KEEP_RENDERED"
rm -f "$RENDERED"

# ---------- 5. models ----------
step "Models (this download can take a while)"
if [ "$DRY" = 0 ] && ! curl -fsS http://127.0.0.1:11434/api/version >/dev/null 2>&1; then
  if [ "$OS" = Darwin ] && [ -d /Applications/Ollama.app ]; then open -a Ollama
  elif has brew && [ "$OS" = Darwin ]; then brew services start ollama
  else (ollama serve >/dev/null 2>&1 &); fi
  for _ in $(seq 30); do sleep 2; curl -fsS http://127.0.0.1:11434/api/version >/dev/null 2>&1 && break; done
  curl -fsS http://127.0.0.1:11434/api/version >/dev/null 2>&1 || { echo "Ollama is not running. Start it, then run this script again."; exit 1; }
fi
run "download $MODEL" ollama pull "$MODEL"
for pair in "local-agent $CTX" "local-agent-mcp $MCP_CTX"; do
  set -- $pair
  mf=$(mktemp); printf 'FROM %s\nPARAMETER num_ctx %s\n' "$MODEL" "$2" > "$mf"
  run "create $1 ($2 context)" ollama create "$1" -f "$mf"; rm -f "$mf"
done

# ---------- 6. next steps ----------
step "Done. Next steps"
echo "1. Open a NEW terminal, then:  cd \"$WORKSPACE\" && opencode"
echo "2. Edit the files in context/ with your own details (look for [BRACKETS])."
want google && echo "3. Google: follow 'Google Docs, Sheets and Drive' in LOCAL-AI-SETUP-GUIDE.md, then save the JSON as $SECRET"
want finance && echo "5. Finance: cd \"$WORKSPACE/finance\" && opencode, press Tab until finance. Drop statements in finance/statements."
want metricool && echo "4. Metricool: run  opencode mcp auth metricool  and log in."
echo "Check MCP servers any time with:  opencode mcp list"
