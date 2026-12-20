# Local AI Setup Guide

A free AI coding and work assistant that runs **entirely on your own computer**. No subscription, no account, and your files and prompts never leave your machine unless you ask for an online action.

**What you get**
- **Ollama** runs the AI model on your PC (GPU if you have one).
- **OpenCode** is the assistant: it reads and edits files, runs commands, and uses add-on tools (MCP servers). It runs in a terminal, in a browser tab (`opencode web`), or in the OpenCode desktop app.
- **Cline** (optional) is the same idea inside VS Code.
- Optional modules: video editing, data analysis, personal finance, Google Docs/Sheets/Drive/Gmail, Metricool scheduling, local image generation.

Honest expectations: a local model on a gaming PC is much smaller than paid cloud AI. It's good for everyday coding, file chores, data cleanup and scripted video work, but it's slower and makes more mistakes. Review what it does.

---

## 1. Pick a model for your hardware

The assistant needs a model that is good at **tool calling** (using its file and shell tools). Older "coder" models such as qwen2.5-coder write the tool call as text instead of running it, so we use **Qwen 3.5**, which supports tools (and can look at images).

| Your hardware | Model | Context | Notes |
|---|---|---|---|
| No NVIDIA GPU, or under 6 GB VRAM | `qwen3.5:4b` (3.3 GB) | 32k | Runs on CPU/RAM. Slow but works. 16 GB RAM recommended. |
| 6 to 11 GB VRAM (e.g. RTX 3060/4060/5060 8 GB) | `qwen3.5:9b` (6.6 GB) | 32k | Mostly on GPU. Good everyday choice. |
| 12 to 23 GB VRAM | `qwen3.5:9b` | 64k | Fully on GPU with room for long tasks. |
| 24 GB VRAM or more | `qwen3.5:27b` (17 GB) | 32k | Noticeably smarter. |
| Apple Silicon Mac | by unified memory: 8 GB → 4b, 16 to 32 GB → 9b, 48 GB+ → 27b | | Ollama uses about two thirds of RAM as GPU memory. |

Find your VRAM on Windows: Task Manager → Performance → GPU → "Dedicated GPU memory", or run `nvidia-smi`.

**Why context size matters:** OpenCode's own instructions plus your rules already use about 12k tokens. Each add-on tool server (MCP) adds another 15k to 20k tokens of tool descriptions. That's why the setup creates two model versions: `local-agent` (normal work) and `local-agent-mcp` (64k, used only by the agent that has MCP tools switched on).

---

## 2. Quick start with the setup script

The kit has two scripts that ask a few questions (GPU memory, workspace folder, add-ons), install what's missing, set the privacy options, write your config and download the model. They **never overwrite** an existing file: if one exists they write `name.suggested` next to it for you to compare.

Always try a dry run first, it shows every step and changes nothing.

**Windows 10/11** (PowerShell, no admin needed):
```powershell
cd path\to\shareable-friend-kit
powershell -ExecutionPolicy Bypass -File .\setup.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

**macOS / Linux:**
```bash
cd path/to/shareable-friend-kit
bash setup.sh --dry-run
bash setup.sh
```

Then open a **new** terminal, go to your workspace folder and run `opencode`. Skip to section 5.

---

## 3. Manual install (if you prefer doing it yourself)

### 3.1 Ollama
- Windows: `winget install --id Ollama.Ollama --exact` (or the installer from https://ollama.com/download)
- macOS: `brew install ollama` or the app from https://ollama.com/download
- Linux: see https://ollama.com/download/linux (read the install script before running it)

Download the model from the table, then make the two context versions:
```bash
ollama pull qwen3.5:9b
```
Create a text file `Modelfile` containing:
```
FROM qwen3.5:9b
PARAMETER num_ctx 32768
```
and run `ollama create local-agent -f Modelfile`. Repeat with `num_ctx 65536` for `local-agent-mcp`.

### 3.2 OpenCode
Needs Node.js 20+ (`winget install --id OpenJS.NodeJS.LTS --exact`, `brew install node`, or https://nodejs.org).
```bash
npm install -g opencode-ai
```
Copy `templates/opencode.template.json` to `~/.config/opencode/opencode.json` (Windows: `C:\Users\<you>\.config\opencode\opencode.json`) and replace the `{{...}}` placeholders: `{{BASE_MODEL}}` with your model, `{{CTX}}` and `{{MCP_CTX}}` with the context sizes, `{{GOOGLE_ENABLED}}` / `{{METRICOOL_ENABLED}}` with `true` or `false`, `{{GOOGLE_SECRET_PATH}}` with the path from section 6.4.

Ways to run it:
- Terminal: `opencode` inside your workspace folder.
- Browser UI: `opencode web` (served from your own PC).
- Desktop app: download from https://opencode.ai if one is offered for your OS. It uses the same config.

### 3.3 VS Code + Cline (optional)
1. Install the extension: `code --install-extension saoudrizwan.claude-dev` (or search "Cline" in Extensions).
2. Open the Cline panel → settings: **API Provider: Ollama**, **Base URL:** `http://127.0.0.1:11434`, **Model:** `local-agent` (or `local-agent-mcp` when you turn on MCP servers).
3. Cline reads `AGENTS.md` in your workspace automatically.
4. MCP servers: Cline panel → MCP Servers → Configure (file: `~/.cline/data/settings/cline_mcp_settings.json`). Keep them **disabled** and switch on only the one you need for a task; several at once overflow a local model's context.
5. Cline asks before each tool call by default. Leave auto approve off for anything that writes or uploads.

---

## 4. Privacy lockdown

The setup script does all of this. Here is what each part does, so you can check it.

| Setting | Where | Effect |
|---|---|---|
| `OLLAMA_HOST=127.0.0.1:11434` | user environment variable | Only your own computer can talk to Ollama (never `0.0.0.0`). |
| `OLLAMA_NO_CLOUD=1` | user environment variable | Turns off Ollama cloud models and web search. |
| `OLLAMA_KEEP_ALIVE=5m` | user environment variable | Frees GPU memory 5 minutes after the last request (handy before gaming, rendering or image generation). |
| `OLLAMA_FLASH_ATTENTION=1`, `OLLAMA_KV_CACHE_TYPE=q8_0` | user environment variables | Less memory for long context. |
| `"enabled_providers": ["ollama"]` | opencode.json | OpenCode can only use your local Ollama, no cloud AI. |
| `"share": "disabled"` | opencode.json | No session sharing links. |
| `"webfetch": "deny"`, `"websearch": "deny"` | opencode.json | The assistant can't browse the web. |
| `OPENCODE_DISABLE_MODELS_FETCH=1` | environment variable | OpenCode doesn't download the online model catalogue. |
| `DO_NOT_TRACK=1`, `HYPERFRAMES_NO_TELEMETRY=1` | environment variables | Telemetry opt-outs for tools that respect them. |
| `"telemetry.telemetryLevel": "off"` | VS Code settings | VS Code and Cline telemetry off. |
| `AGENTS.md` privacy rule | your workspace | Tells the assistant: never send files or prompts anywhere; any upload only after asking you, file by file. |

**Check it works:**
- `netstat -an | findstr 11434` (Windows) or `lsof -i :11434` (Mac/Linux) shows `127.0.0.1:11434`, not `0.0.0.0`.
- `ollama ps` shows the model and how much is on the GPU.
- Pull your network cable or turn off Wi-Fi: OpenCode still answers. (Add-ons like Google and Metricool obviously need internet.)

**Online add-ons are the exception, on purpose.** Google and Metricool must send data to their services. The config makes every write, upload, share or schedule **ask you first** (reads run freely), and the AGENTS.md rule tells the assistant to list each file and where it's going before it asks.

---

## 5. Using it day to day

- Work inside your workspace folder; OpenCode loads `AGENTS.md` from it and `~/.config/opencode/AGENTS.md` for rules that apply everywhere.
- Fill in the `context/*.md` templates (look for `[BRACKETS]`). `AGENTS.md` links them and tells the assistant to read only the one that matches the task, which keeps the small model's context free.
- **Tab** switches agents: `build` (default, files and shell), `plan` (read only), `google` (Docs, Sheets, Drive, Gmail), `social` (Metricool + Drive uploads) and `finance` (offline, its own folder only) if you enabled those add-ons. They are separate because a local model can't hold every tool description at once.
- Skills: OpenCode loads `SKILL.md` folders from `~/.config/opencode/skills/` (and `~/.claude/skills/` if you used Claude Code). Hide ones you don't use with `"permission": { "skill": { "name": "deny" } }`, each costs a little context.
- The first reply after the model loads is slow (it processes the whole prompt). Later replies in the same session are faster.
- If you see "the prompt is longer than the context length", or a session keeps "compacting" and never finishes, the agent has too many MCP tools for its context. OpenCode keeps 8k tokens free for the answer, so tools plus instructions must stay well under (context size minus 8k). Give each big MCP server its own agent.
- `opencode mcp list` shows your add-on servers and whether they are connected.

---

## 6. Optional modules

### 6.1 Video editing (ffmpeg + HyperFrames)
- Install: `winget install --id Gyan.FFmpeg --exact` (Mac: `brew install ffmpeg`) and `npm install -g hyperframes`.
- `hyperframes doctor` checks everything; `hyperframes init my-reel --example blank --resolution portrait` then `hyperframes render` makes a local MP4.
- Never use `hyperframes publish`, `cloud`, `lambda` or `cloudrun`: they upload your project.
- Subtitles locally: `pip install faster-whisper` (uses your NVIDIA GPU when available).
- A desktop video editor with its own MCP server can be added to `opencode.json` under `"mcp"` as `{"type": "local", "command": ["path/to/editor", "--mcp"], "enabled": true}`. Give it its own agent (like `social`) so its tools don't crowd the default one.
- Fill in `context/video-and-reels-workflow.md` (camera names, LUTs, style).

### 6.2 Data analysis
- Drop files in `data-inbox/` or paste data in the chat; the assistant follows `context/data-analysis-preferences.md` and saves results to `reports/`.
- For bigger data: `pip install pandas` and ask it to write a small script instead of reading the whole file into the chat.

### 6.2b Personal finance
- The setup script's `finance` add-on creates `finance/` (with `statements/`, `ledger.csv`, `assets.csv`, `scripts/`, `reports/` and its own `AGENTS.md`) and installs pandas, openpyxl, pdfplumber and matplotlib (`pip install --user`).
- Start OpenCode **inside** the folder (`cd finance`, then `opencode`) and press Tab until **finance**. The agent can only edit inside that folder, can't change `statements/`, has no internet tools, and asks before every command.
- Every number must come from a Python script the agent writes and runs; small models get mental arithmetic wrong. Check its scripts in `scripts/`.
- Banks often send password-protected PDFs. The agent asks for the password each time and doesn't save it. Scanned image-only PDFs have no text: download CSV/Excel instead.
- Edit the categories and account names in `finance/AGENTS.md` to fit you.

### 6.3 Local image generation (ComfyUI)
- Use the **ComfyUI portable package for NVIDIA** (github.com/comfyanonymous/ComfyUI releases). RTX 50 series cards need a build with CUDA 12.8 or newer; the current portable package includes it.
- For 8 GB VRAM: SDXL Lightning (4 to 8 steps) is the easiest fast option; Flux schnell in GGUF Q4 works but is slower and needs the ComfyUI-GGUF node.
- Stop the AI model first to free VRAM: `ollama stop local-agent`.
- Downloads are large (5 to 15 GB). Check each model's license before using images commercially.

### 6.4 Google Docs, Sheets and Drive
Uses the open source server **workspace-mcp** (github.com/taylorwilsdon/google_workspace_mcp), run by `uvx` (install uv: `winget install --id astral-sh.uv --exact` or `brew install uv`). The kit pins version 2.10.2; check for newer releases and known issues before changing it.

1. Go to https://console.cloud.google.com and create a project (e.g. "local-ai").
2. **APIs & Services → Library**: enable **Google Docs API**, **Google Sheets API**, **Google Drive API** and **Gmail API**. The google agent can read and search your email; sending is blocked in the config.
3. **Google Auth Platform** (older consoles: "OAuth consent screen"): set an app name and your email, audience **External**, and add your own Google account under **Test users**.
4. **Clients → Create client → Application type: Desktop app**. Download the JSON.
5. Save it as `C:\Users\<you>\.google_workspace_mcp\client_secret.json` (Mac/Linux: `~/.google_workspace_mcp/client_secret.json`). Never share this file or commit it to git.
6. In OpenCode press Tab until **google**, ask for something like "list my recent spreadsheets". A browser window opens for Google sign in the first time.
7. While the app is in "Testing" mode Google may ask you to sign in again after about a week. That's normal for personal use.
8. Add your Google address to the server's `environment` block in `opencode.json`: `"USER_GOOGLE_EMAIL": "you@gmail.com"`. Otherwise every tool call needs the email and small models often forget it.
9. Do the first sign-in from the normal `opencode` window, not `opencode run "..."`. After you approve, Google sends the browser back to `http://localhost:8000/oauth2callback`, a tiny server on your own PC that only exists while OpenCode is open. If you see "can't reach localhost", OpenCode had already closed: open it, ask again, and use the new link.

The kit runs it with `--tool-tier extended` and `--disabled-tools` turning off everything beyond the core set except `get_spreadsheet_info` (lists a spreadsheet's tabs). That keeps the prompt small and leaves out every tool that changes sharing, so share folders by hand in Drive. The server can upload any file your account can read, which is why every upload or edit asks you first. Read the file path in the prompt before you approve.

### 6.5 Metricool (social media scheduling)
- Metricool's MCP server is online (`https://ai.metricool.com/mcp`); it's in the template and switched on if you chose it.
- Run `opencode mcp auth metricool` once and log in.
- Metricool needs your media at a public link. Share one Drive folder "anyone with the link" by hand once; files uploaded into it inherit that. Flow in the `social` agent: render → you approve → upload to that Drive folder (asks you) → schedule in Metricool (asks you).
- Metricool's tool descriptions alone are about 20k tokens, so it needs the 64k model.

---

## 7. Troubleshooting

| Problem | Fix |
|---|---|
| `opencode` not found | Open a new terminal (PATH refresh). On Linux/Mac check `npm prefix -g` is on PATH. |
| Model writes `{"name": ..., "arguments": ...}` as text instead of doing it | The model can't call tools. Use a Qwen 3.5 model from the table. |
| "prompt is longer than the context length", or endless "compacting" | Too many MCP tools for the model's context: one big MCP server per agent, and use `local-agent-mcp`. |
| Very slow replies | `ollama ps`: if much of the model is on CPU, pick a smaller model or a smaller context. Close games and other GPU apps. |
| Ollama not reachable | Start Ollama from the Start menu (Windows), the menu bar app (Mac), or `systemctl start ollama` (Linux). |
| An MCP server shows "failed" in `opencode mcp list` | Run its command by hand in a terminal to see the error (e.g. `uvx workspace-mcp==2.10.2 --help`). |
| Changed a setting and nothing happened | Quit and restart OpenCode; running sessions keep the old config. |

## 8. Uninstall
- `npm uninstall -g opencode-ai` (and `hyperframes`), uninstall Ollama from Apps (or `brew uninstall ollama`).
- Models live in `~/.ollama/models` (several GB): delete the folder to free the space.
- Remove the environment variables listed in section 4 (Windows: "Edit environment variables for your account").
