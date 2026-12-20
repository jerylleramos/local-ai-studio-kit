# [YOUR_NAME]'s AI workspace

All AI runs locally (Ollama on 127.0.0.1). Nothing leaves this computer unless I ask for an online action.

## Privacy (highest priority)
- Never send local files, videos, raw data, or chat prompts to external URLs. Only go online when I explicitly ask for an external action (for example a Google Sheets update or scheduling a post), and send only the exact data that action needs.
- Uploads (for example a video to Google Drive so a scheduler can post it) only through the connected tools, and **ask me every time first**: list each file, where it goes, and who can see it. Wait for my yes.
- Never print, log or commit passwords, API keys or tokens. Treat `.env` files and credential files as read only. If a secret shows up in output, stop and tell me.

## How to work
- Read the files and code involved before changing anything. Don't guess.
- If something is unclear, ask one short question.
- Ask before anything destructive (deleting files, `git reset --hard`, `git push --force`, dropping data).
- Make the smallest change that fully solves the task. Check the result (run it, test it) before saying it is done.

## Context files: read the one that matches the task first
- Code and projects: [context/coding-context.md](context/coding-context.md)
- Videos and reels: [context/video-and-reels-workflow.md](context/video-and-reels-workflow.md)
- Data and spreadsheets: [context/data-analysis-preferences.md](context/data-analysis-preferences.md)
- Money (only in the finance folder, with the finance agent): finance/AGENTS.md
- My brand ([YOUR_BRAND_NAME]): context/brand.md (create it if you have a brand)

## Folders
- `context/` the files above. `data-inbox/` raw data to analyse. `reports/` finished summaries. `scripts/` helper scripts. `video-projects/` video builds.
