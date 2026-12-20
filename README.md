# Local AI Studio Kit

A free AI assistant for coding, documents, spreadsheets, personal finance, video and social media, running **on your own computer**. No subscription and no AI account. Your files and chats stay on your machine; the only exceptions are online actions you switch on and approve one at a time (Google, Metricool).

It is built from open source parts:

| Part | What it does |
|---|---|
| [Ollama](https://ollama.com) | Runs the AI model on your PC, using your NVIDIA GPU or Apple Silicon if you have one. |
| [Qwen 3.5](https://ollama.com/library/qwen3.5) | The model. Free, can use tools, can look at images. Size picked for your hardware. |
| [OpenCode](https://opencode.ai) | The assistant. Reads and edits files, runs commands, and uses add-on tools (MCP servers). Terminal, browser or desktop app. |
| [Cline](https://cline.bot) (optional) | The same idea inside VS Code. |

> **Be realistic.** A local model is much smaller than paid cloud AI. It's fine for everyday file chores, spreadsheets, small coding tasks and scripted video work, but it is slower (expect 30 seconds to 2 minutes a reply) and it makes mistakes. **Read what it proposes before you approve it.** See [Known limits](#known-limits).

---

## Contents

- [What you get](#what-you-get)
- [Requirements](#requirements)
- [Quick start](#quick-start)
- [What the setup script does](#what-the-setup-script-does)
- [Using it](#using-it)
- [Agents](#agents)
- [Add-ons](#add-ons)
- [Privacy and safety](#privacy-and-safety)
- [Known limits](#known-limits)
- [Repository layout](#repository-layout)
- [Updating](#updating)
- [Troubleshooting and uninstall](#troubleshooting-and-uninstall)

---

## What you get

- **A workspace folder** (default `C:\AI-Studio` or `~/AI-Studio`) with an `AGENTS.md` rule file that tells the assistant how to behave, plus short "context" files about you (coding style, video workflow, data preferences) that you fill in.
- **A locked-down config.** Local model only, no web browsing, no telemetry where it can be switched off. Anything that writes, uploads, shares or schedules online **asks you first**.
- **Separate agents for separate jobs** (press **Tab** to switch). Each one sees only the tools it needs, which keeps the small model focused and stops it from touching things it shouldn't.
- **Optional add-ons:** video tools, data analysis, personal finance, Google Docs/Sheets/Drive/Gmail, Metricool social scheduling.

## Requirements

| | Minimum | Better |
|---|---|---|
| OS | Windows 10/11, macOS 13+, or a recent Linux | |
| RAM | 16 GB | 32 GB |
| GPU | none (runs on CPU, slowly) | NVIDIA with 8 GB+ VRAM, or Apple Silicon with 16 GB+ |
| Disk | 10 GB free | 25 GB free (bigger models, video tools) |
| Internet | for the install and model download only | |

The script picks the model for you:

| GPU memory | Model | Context |
|---|---|---|
| none or under 6 GB | `qwen3.5:4b` | 32k |
| 6 to 11 GB (e.g. RTX 3060/4060/5060 8 GB) | `qwen3.5:9b` | 32k |
| 12 to 23 GB | `qwen3.5:9b` | 64k |
| 24 GB or more | `qwen3.5:27b` | 32k |

Agents that use online add-ons always get a 64k version (`local-agent-mcp`), because tool descriptions are large.

## Quick start

1. **Get the kit.** Clone this repo, or on GitHub click **Code → Download ZIP** and unzip it (no GitHub account needed).
   ```bash
   git clone https://github.com/jerylleramos/local-ai-studio-kit.git
   cd local-ai-studio-kit
   ```
2. **Dry run first.** It shows every step and changes nothing.
   - Windows (PowerShell, no admin needed):
     ```powershell
     powershell -ExecutionPolicy Bypass -File .\setup.ps1 -DryRun
     ```
   - macOS / Linux:
     ```bash
     bash setup.sh --dry-run
     ```
3. **Run it for real**, without the dry-run flag. Answer the questions (GPU memory is detected for you; press Enter to accept a default).
4. **Open a new terminal** so the new settings load, then:
   ```bash
   cd C:\AI-Studio        # or ~/AI-Studio
   opencode
   ```
5. **Fill in your context.** Open the files in `context/` and replace everything in `[BRACKETS]`. Also fill in `[YOUR_NAME]` in `AGENTS.md`.

Try: *"List the files in this folder and tell me what each one is for."* The first reply is slow while the model loads.

### Script options

| Windows | macOS / Linux | Meaning |
|---|---|---|
| `-DryRun` | `--dry-run` | Show what would happen, change nothing. |
| `-SelfTest` | `--self-test` | Check the script itself (model picker, templates). |
| `-Yes` | `--yes` | Accept every default without asking. |
| `-Vram 8` | `VRAM=8` | GPU memory in GB (0 = none). |
| `-Workspace D:\AI` | `WORKSPACE=~/AI` | Workspace folder. |
| `-AddOns data,finance,google` | `ADDONS=data,finance,google` | Pick add-ons: `video`, `data`, `finance`, `google`, `metricool`. |

Example: `bash setup.sh --yes` with `VRAM=0 ADDONS=data,finance` set before it.

## What the setup script does

In order, and it tells you each step:

1. **Asks** about GPU memory, the workspace folder and add-ons, then shows a summary and asks "Continue?".
2. **Installs what's missing**, using official sources only:
   - Windows: `winget` (Ollama.Ollama, OpenJS.NodeJS.LTS, Gyan.FFmpeg, astral-sh.uv, Python.Python.3.13) and `npm` (`opencode-ai`, `hyperframes`).
   - macOS: Homebrew.
   - Linux: Ollama's official installer, which is **downloaded to a temp file for you to read first** and run only after you say yes.
3. **Sets privacy options** as user-level environment variables (no admin): Ollama only on `127.0.0.1`, Ollama cloud off, telemetry opt-outs. On Linux it can optionally write these into Ollama's systemd service (asks, uses sudo).
4. **Creates the workspace** and copies the templates. **It never overwrites a file**: if one exists, it writes `name.suggested` next to it for you to compare.
5. **Writes `~/.config/opencode/opencode.json`** from `templates/opencode.template.json`, and checks that the result is valid JSON.
6. **Downloads the model** and creates `local-agent` and `local-agent-mcp` (the same model with different context sizes).
7. **Prints next steps** for the add-ons you picked.

Re-running it is safe: installed tools are skipped and existing files are never replaced.

## Using it

- Start it **inside your workspace folder**: `opencode`. It loads `AGENTS.md` from that folder, plus `~/.config/opencode/AGENTS.md` if you want rules for every folder.
- **Tab** switches agents, and the current agent is shown at the bottom.
- **Approvals:** when the assistant wants to do something that needs permission, OpenCode shows the exact command or file and waits. Read it. "Allow once" is the safe choice.
- **Browser UI:** `opencode web` (served from your own PC). VS Code: the Cline extension (see the guide, section 3.3).
- **Add-on status:** `opencode mcp list`.
- **Start a new session** (`/new`) when you change topic. Long sessions fill the context and slow the model down.

Prompts that work well with a small model: short, one task at a time, and name the files. For example, *"Read data-inbox/sales.csv and write a script in scripts/ that totals column C by month"* works better than *"analyse my business"*.

## Agents

| Agent | For | Tools it can use | Asks before |
|---|---|---|---|
| `build` (default) | Everyday files, code, scripts | Files and terminal in your workspace | Commands and edits (OpenCode defaults) |
| `plan` | Thinking and planning | Read only | |
| `google` (add-on) | Google Docs, Sheets, Drive, Gmail | Read and search freely. **Sending email is blocked.** | Every edit, upload or new file |
| `social` (add-on) | Uploading media to Drive, scheduling with Metricool | Drive + Metricool | Every upload, share and schedule |
| `finance` (add-on) | Statements, bills, spending, net worth | Only the `finance` folder. **No internet tools.** | Every command |

Why separate agents? Each online add-on adds 15k to 30k tokens of tool descriptions. A local model can't hold them all at once: the prompt overflows, and OpenCode gets stuck "compacting" forever. One add-on per agent avoids that and limits what each agent can touch.

## Add-ons

Details and step-by-step setup are in **[LOCAL-AI-SETUP-GUIDE.md](LOCAL-AI-SETUP-GUIDE.md)**, section 6.

### Video (`video`)
Installs ffmpeg and [HyperFrames](https://hyperframes.heygen.com) (HTML-to-video renderer). Everything renders locally. Never use `hyperframes publish`, `cloud`, `lambda` or `cloudrun`; those upload your project. Fill in `context/video-and-reels-workflow.md`.

### Data analysis (`data`)
Adds `context/data-analysis-preferences.md`. Drop files in `data-inbox/`; results go to `reports/`.

### Personal finance (`finance`)
Creates `finance/` in your workspace:

```
finance/
  AGENTS.md      rules for the finance agent (edit the categories and account names)
  statements/    put bank, e-wallet and credit card exports and bills here (CSV, XLSX, PDF)
  ledger.csv     one row per transaction, built by the agent
  assets.csv     balance snapshots for a net-worth trend
  scripts/       the Python the agent writes
  reports/       monthly summaries
```

It also installs pandas, openpyxl, pdfplumber and matplotlib for your user. To use it:

```bash
cd C:\AI-Studio\finance     # start OpenCode *inside* this folder
opencode                    # then press Tab until "finance"
```

Then ask, for example, *"Import statements/bank-2026-11.csv into the ledger, then show spending by category for November."*

Built-in safety:
- The agent **must use Python for every number**. Small models are bad at mental arithmetic.
- It **cannot edit `statements/`** (your originals).
- It **cannot touch files outside the folder**.
- It **has no internet tools**.
- It **asks before every command**.
- Password-protected PDF statements: it asks for the password each time and never saves it.
- Scanned (image-only) PDFs have no text and aren't supported. Download the CSV or Excel version from your bank instead.

### Google Docs, Sheets, Drive and Gmail (`google`)
Uses the open source [workspace-mcp](https://github.com/taylorwilsdon/google_workspace_mcp) server (pinned to 2.10.2) with **your own** Google Cloud OAuth client, so no third party ever holds your Google access. One-time setup takes about 10 minutes: create a free Google Cloud project, enable 4 APIs, make a "Desktop app" client and save its JSON. See guide section 6.4.

- **Cost:** none. These APIs are free for personal use, and you never need to add a billing account.
- **Reads** (search, read a doc, sheet or email) run without asking. **Writes** (edit a sheet, upload, create) ask first. **Sending email is blocked** in the config.
- While your Google app is in "Testing" mode, Google asks you to sign in again about once a week.

### Metricool (`metricool`)
Social media scheduling through Metricool's official MCP server (needs a Metricool account). Run `opencode mcp auth metricool` once. Metricool needs a public link to your media, so the flow in the `social` agent is: you approve the final video, it uploads to a Drive folder you shared by link (asks), then it schedules (asks).

## Privacy and safety

**What stays on your computer:** the model, every chat, every file the assistant reads, and all analysis. Turn off Wi-Fi and the base assistant still works.

**What goes online, and only when you approve it:** Google and Metricool actions, and only the exact data that action needs.

How that is enforced:

| Layer | Setting |
|---|---|
| Ollama | Listens on `127.0.0.1` only. `OLLAMA_NO_CLOUD=1` turns off cloud models and web search. No Ollama account needed: if it asks you to sign in, you can skip that. |
| OpenCode | `enabled_providers: ["ollama"]` (no cloud AI), `share: disabled`, web fetch and web search denied, online model list not downloaded. |
| Per-agent permissions | Online tools are off by default and switched on only in their own agent. Writes, uploads, shares and schedules are set to **ask**. Gmail send is **denied**. The finance agent is boxed into its folder. |
| `AGENTS.md` rules | Never send files or prompts anywhere; for any upload, list each file, its destination and who can see it, then wait for a yes. Never print or commit secrets. |
| Telemetry | `DO_NOT_TRACK=1`, HyperFrames opt-outs, and `telemetry.telemetryLevel: off` in VS Code (covers Cline). |

Full table and how to verify it yourself: guide section 4.

**Secrets:** your Google `client_secret.json` and sign-in tokens live in `~/.google_workspace_mcp/`, outside the workspace. **Never put them in a repo**, and never paste them into a chat. If you fork this kit, the included `.gitignore` blocks common secret files, but check `git status` before every commit anyway.

## Known limits

- **The model can go off-script.** Rules in `AGENTS.md` are instructions, not walls; a small model sometimes "decides" an exception applies. Real example from testing: asked to set up Gmail, a 9b model copied a Google client secret into a new file in the workspace and edited unrelated files. That's why the important limits are also set as **permissions** in `opencode.json`, which the model can't override. Keep approvals on, and read each one.
- **Numbers:** don't trust a total the model wrote in its own words. Ask it to compute with a script (the finance agent is told to always do this).
- **Speed:** replies that use online tools take 1 to 3 minutes. The first reply after a pause reloads the model.
- **One request at a time:** Ollama answers one request at a time by default. Two OpenCode windows working at once means one waits.
- **Not a cloud-AI replacement for hard problems:** large refactors, tricky bugs and long documents are better done in small steps.

## Repository layout

```
README.md                    this file
LOCAL-AI-SETUP-GUIDE.md      the full manual: manual install, privacy details, add-on setup, troubleshooting
setup.ps1                    Windows setup (interactive, -DryRun / -SelfTest)
setup.sh                     macOS / Linux setup (interactive, --dry-run / --self-test)
.gitignore                   keeps secrets and personal data out of git
templates/
  AGENTS.md                  workspace rules (privacy first)
  coding-context.md          your coding standards and projects
  video-and-reels-workflow.md
  data-analysis-preferences.md
  opencode.template.json     OpenCode config with {{PLACEHOLDERS}} filled in by the scripts
  finance/                   AGENTS.md, ledger.csv, assets.csv for the finance add-on
```

## Updating

- **OpenCode:** `npm install -g opencode-ai@latest` (it also tells you when an update exists).
- **Ollama:** the app updates itself on Windows and macOS. On Linux, re-run the installer.
- **Model:** `ollama pull qwen3.5:9b`, then re-create the variants (guide section 3.1).
- **Google server:** the version is pinned on purpose. Before changing `workspace-mcp==2.10.2` in `opencode.json`, read its release notes.
- **This kit:** `git pull`, then re-run the setup script. It skips what is installed and writes `.suggested` files for anything that changed, so you can merge by hand.

## Troubleshooting and uninstall

Most common problems:

| Problem | Fix |
|---|---|
| `opencode` not found | Open a new terminal. |
| Model types `{"name": ..., "arguments": ...}` instead of doing it | That model can't use tools. Use Qwen 3.5. |
| "prompt is longer than the context length", or endless "compacting" | Too many add-on tools in one agent. Keep one online add-on per agent, on the 64k model. |
| Very slow | Run `ollama ps`. If a lot of the model runs on CPU, choose a smaller model or close games and other GPU apps. |
| Google sign-in page says "can't reach localhost" | OpenCode closed before Google sent you back. Open `opencode`, ask again, and use the new link. |
| Nothing happens for minutes | Another OpenCode window may be using the model. Ollama works through requests one at a time. |

More fixes, and how to uninstall everything: guide sections 7 and 8.

## License

[MIT](LICENSE). Free to use, change and share.
