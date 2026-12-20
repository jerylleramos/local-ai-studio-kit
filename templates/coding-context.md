# Coding context

## My setup
- OS: [Windows 11 / macOS / Linux]. Shell: [PowerShell / bash / zsh].
- Languages and tools I use: [e.g. Python 3.12, Node 22, Git].
- My projects live in: [e.g. D:\projects or ~/code].

## Standards
- Read the existing code and follow its style and structure. No new dependency for something a few lines can do.
- Smallest complete change. No unused options or "for later" code. Comment only the why.
- Every new feature: describe it first (issue or note), build it, run the existing tests, add a test for the happy path and an edge case.
- Security: never hard code secrets (use environment variables). Validate input from users and files. Check new packages for the exact name (typosquatting) before installing.

## Git
- Stage files by name (`git add path/to/file`), never `git add .`.
- One branch per change. Never force push or reset hard without asking me.
- Commit messages: short summary line, then why.

## Repos
| Repo | Path | Notes (how to run, test, deploy) |
|---|---|---|
| [project-name] | [path] | [e.g. `npm test` before every PR] |
