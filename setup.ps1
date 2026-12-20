# Local AI setup for Windows 10/11 (Ollama + OpenCode, 100% local by default).
# Run in PowerShell:  powershell -ExecutionPolicy Bypass -File .\setup.ps1
# Options: -DryRun (show what would happen, change nothing)  -SelfTest (check the model picker)
#          -Yes (accept defaults)  -Vram 8  -Workspace C:\AI-Studio  -AddOns video,data,finance,google,metricool
param(
    [switch]$DryRun,
    [switch]$SelfTest,
    [switch]$Yes,
    [int]$Vram = -1,
    [string]$Workspace = '',
    [string]$AddOns = $null
)
$ErrorActionPreference = 'Stop'
$KitDir = $PSScriptRoot

# ---------- model plan: VRAM (GB, 0 = no NVIDIA GPU) -> model + context ----------
function Get-ModelPlan([int]$gb) {
    if ($gb -ge 24) { return @{ Model = 'qwen3.5:27b'; Ctx = 32768; McpCtx = 65536 } }
    if ($gb -ge 12) { return @{ Model = 'qwen3.5:9b';  Ctx = 65536; McpCtx = 65536 } }
    if ($gb -ge 6)  { return @{ Model = 'qwen3.5:9b';  Ctx = 32768; McpCtx = 65536 } }
    return @{ Model = 'qwen3.5:4b'; Ctx = 32768; McpCtx = 65536 }
}

if ($SelfTest) {
    $cases = @{ 0 = 'qwen3.5:4b'; 4 = 'qwen3.5:4b'; 6 = 'qwen3.5:9b'; 8 = 'qwen3.5:9b'; 12 = 'qwen3.5:9b'; 16 = 'qwen3.5:9b'; 24 = 'qwen3.5:27b'; 48 = 'qwen3.5:27b' }
    $fail = 0
    foreach ($k in $cases.Keys) { $p = Get-ModelPlan $k; if ($p.Model -ne $cases[$k]) { Write-Host "FAIL vram=$k got $($p.Model)"; $fail++ } }
    if (-not (Test-Path (Join-Path $KitDir 'templates\finance\AGENTS.md'))) { Write-Host 'FAIL finance template missing'; $fail++ }
    if ((Get-ModelPlan 8).Ctx -ne 32768 -or (Get-ModelPlan 16).Ctx -ne 65536) { Write-Host 'FAIL context sizes'; $fail++ }
    if (-not (Test-Path (Join-Path $KitDir 'templates\opencode.template.json'))) { Write-Host 'FAIL templates missing'; $fail++ }
    if ($fail) { Write-Host "$fail self-test failure(s)"; exit 1 } else { Write-Host 'Self-test passed'; exit 0 }
}

# ---------- helpers ----------
function Ask([string]$q, [string]$default) {
    if ($Yes) { return $default }
    $a = Read-Host "$q [$default]"
    if ([string]::IsNullOrWhiteSpace($a)) { return $default } else { return $a.Trim() }
}
function AskYesNo([string]$q, [bool]$default) {
    $d = 'n'; if ($default) { $d = 'y' }
    return ((Ask "$q (y/n)" $d) -match '^[yY]')
}
function Step([string]$text) { Write-Host ''; Write-Host "==> $text" -ForegroundColor Cyan }
function Run([string]$what, [scriptblock]$action) {
    if ($DryRun) { Write-Host "   [dry run] $what" -ForegroundColor Yellow; return }
    Write-Host "   $what"
    & $action
}
function Has([string]$cmd) { return [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }
function Refresh-Path { $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User') }
function Winget-Install([string]$id, [string]$label) {
    Run "install $label (winget $id)" {
        winget install --id $id --exact --silent --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -ne 0) { throw "winget could not install $label" }
        Refresh-Path
    }
}
function Write-NewFile([string]$path, [string]$content) {
    # Never overwrite: an existing file gets a .suggested copy next to it.
    $target = $path
    if (Test-Path $path) { $target = "$path.suggested"; Write-Host "   $path exists, writing $target instead (compare and merge by hand)" -ForegroundColor Yellow }
    Run "write $target" {
        New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
        [IO.File]::WriteAllText($target, $content, (New-Object Text.UTF8Encoding $false))
    }
}

# ---------- 1. questions ----------
Write-Host 'Local AI setup: Ollama + OpenCode, everything runs on this PC.' -ForegroundColor Green
if ($DryRun) { Write-Host 'DRY RUN: nothing will be installed or changed.' -ForegroundColor Yellow }

if ($Vram -lt 0) {
    $detected = 0
    if (Has 'nvidia-smi') {
        $mb = (nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | Select-Object -First 1)
        if ($mb) { $detected = [int][math]::Round([int]$mb / 1024) }
    }
    $Vram = [int](Ask 'NVIDIA GPU memory in GB (0 = no NVIDIA GPU or unsure)' "$detected")
}
$plan = Get-ModelPlan $Vram
if (-not $Workspace) { $Workspace = Ask 'Workspace folder' "$env:SystemDrive\AI-Studio" }

if ($null -eq $AddOns) {
    $list = @()
    if (AskYesNo 'Add video tools (ffmpeg + HyperFrames)?' $false) { $list += 'video' }
    if (AskYesNo 'Add data analysis template?' $true) { $list += 'data' }
    if (AskYesNo 'Add personal finance folder (statements, bills, spending; Python data tools)?' $false) { $list += 'finance' }
    if (AskYesNo 'Add Google Docs/Sheets/Drive (needs a free Google Cloud OAuth client)?' $false) { $list += 'google' }
    if (AskYesNo 'Add Metricool (needs a Metricool account)?' $false) { $list += 'metricool' }
    $AddOns = $list -join ','
}
$want = @{}; foreach ($a in ($AddOns -split ',')) { if ($a.Trim()) { $want[$a.Trim().ToLower()] = $true } }

Write-Host ''
Write-Host "Model: $($plan.Model) with $($plan.Ctx) context ($($plan.McpCtx) for MCP tools)"
Write-Host "Workspace: $Workspace"
Write-Host "Add-ons: $(if ($AddOns) { $AddOns } else { 'none' })"
if (-not (AskYesNo 'Continue?' $true)) { Write-Host 'Stopped, nothing changed.'; exit 0 }

# ---------- 2. tools ----------
Step 'Tools'
if (-not (Has 'winget')) { throw 'winget is missing. Install "App Installer" from the Microsoft Store, then run this again.' }
$ollamaExe = Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'
if ((Has 'ollama') -or (Test-Path $ollamaExe)) { Write-Host '   Ollama already installed' } else { Winget-Install 'Ollama.Ollama' 'Ollama' }
if (Has 'node') { Write-Host "   Node.js $(node -v) already installed" } else { Winget-Install 'OpenJS.NodeJS.LTS' 'Node.js LTS' }
if (Has 'opencode') { Write-Host '   OpenCode already installed' } else { Run 'install OpenCode (npm opencode-ai)' { npm install -g opencode-ai; if ($LASTEXITCODE -ne 0) { throw 'npm could not install opencode-ai' } } }
if ($want['video']) {
    if (Has 'ffmpeg') { Write-Host '   ffmpeg already installed' } else { Winget-Install 'Gyan.FFmpeg' 'FFmpeg' }
    if (Has 'hyperframes') { Write-Host '   HyperFrames already installed' } else { Run 'install HyperFrames (npm hyperframes)' { npm install -g hyperframes } }
}
if ($want['finance']) {
    $py = if (Has 'py') { 'py' } elseif (Has 'python') { 'python' } else { $null }
    if (-not $py) { Winget-Install 'Python.Python.3.13' 'Python 3.13'; Refresh-Path; $py = 'py' }
    Run 'install Python data tools for your user (pandas, openpyxl, pdfplumber, matplotlib)' { & $py -m pip install --user pandas openpyxl pdfplumber matplotlib; if ($LASTEXITCODE -ne 0) { throw 'pip could not install the data tools' } }
}
if ($want['google'] -and -not (Has 'uvx')) { Winget-Install 'astral-sh.uv' 'uv (runs the Google MCP server)' }

# ---------- 3. privacy settings (user level, no admin needed) ----------
Step 'Privacy settings'
$envVars = [ordered]@{
    OLLAMA_HOST = '127.0.0.1:11434'          # only this PC can reach Ollama
    OLLAMA_NO_CLOUD = '1'                   # no Ollama cloud models or web search
    OLLAMA_KEEP_ALIVE = '5m'                # free GPU memory after 5 idle minutes
    OLLAMA_FLASH_ATTENTION = '1'
    OLLAMA_KV_CACHE_TYPE = 'q8_0'           # smaller memory use for long context
    OPENCODE_DISABLE_MODELS_FETCH = '1'     # OpenCode does not download the online model list
    DO_NOT_TRACK = '1'                      # opt out of telemetry in tools that respect it
}
if ($want['video']) { $envVars['HYPERFRAMES_NO_TELEMETRY'] = '1'; $envVars['HYPERFRAMES_NO_UPDATE_CHECK'] = '1'; $envVars['HYPERFRAMES_SKIP_SKILLS'] = '1' }
foreach ($k in $envVars.Keys) { $v = $envVars[$k]; Run "set $k=$v" { [Environment]::SetEnvironmentVariable($k, $v, 'User'); Set-Item "env:$k" $v } }

# ---------- 4. workspace and config ----------
Step 'Workspace and config'
foreach ($d in 'context', 'data-inbox', 'reports', 'scripts', 'video-projects') { $p = Join-Path $Workspace $d; if (-not (Test-Path $p)) { Run "create $p" { New-Item -ItemType Directory -Force $p | Out-Null } } }
$tpl = Join-Path $KitDir 'templates'
Write-NewFile (Join-Path $Workspace 'AGENTS.md') (Get-Content (Join-Path $tpl 'AGENTS.md') -Raw)
Write-NewFile (Join-Path $Workspace 'context\coding-context.md') (Get-Content (Join-Path $tpl 'coding-context.md') -Raw)
if ($want['video']) { Write-NewFile (Join-Path $Workspace 'context\video-and-reels-workflow.md') (Get-Content (Join-Path $tpl 'video-and-reels-workflow.md') -Raw) }
if ($want['finance']) {
    foreach ($d in 'statements', 'reports', 'scripts') { $p = Join-Path $Workspace "finance\$d"; if (-not (Test-Path $p)) { Run "create $p" { New-Item -ItemType Directory -Force $p | Out-Null } } }
    foreach ($f in 'AGENTS.md', 'ledger.csv', 'assets.csv') { Write-NewFile (Join-Path $Workspace "finance\$f") (Get-Content (Join-Path $tpl "finance\$f") -Raw) }
}
if ($want['data']) { Write-NewFile (Join-Path $Workspace 'context\data-analysis-preferences.md') (Get-Content (Join-Path $tpl 'data-analysis-preferences.md') -Raw) }

$secret = (Join-Path $env:USERPROFILE '.google_workspace_mcp\client_secret.json') -replace '\\', '/'
$json = (Get-Content (Join-Path $tpl 'opencode.template.json') -Raw).
    Replace('{{BASE_MODEL}}', $plan.Model).Replace('{{CTX}}', "$($plan.Ctx)").Replace('{{MCP_CTX}}', "$($plan.McpCtx)").
    Replace('{{GOOGLE_SECRET_PATH}}', $secret).
    Replace('{{GOOGLE_ENABLED}}', $(if ($want['google']) { 'true' } else { 'false' })).
    Replace('{{METRICOOL_ENABLED}}', $(if ($want['metricool']) { 'true' } else { 'false' }))
$null = $json | ConvertFrom-Json   # fails loudly if the template produced invalid JSON
Write-NewFile (Join-Path $env:USERPROFILE '.config\opencode\opencode.json') $json

# ---------- 5. models ----------
Step 'Models (this download can take a while)'
Refresh-Path
if (-not $DryRun) {
    $up = $false
    try { Invoke-RestMethod 'http://127.0.0.1:11434/api/version' -TimeoutSec 3 | Out-Null; $up = $true } catch {}
    if (-not $up) {
        $app = Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama app.exe'
        if (Test-Path $app) { Start-Process $app }
        for ($i = 0; $i -lt 30 -and -not $up; $i++) { Start-Sleep 2; try { Invoke-RestMethod 'http://127.0.0.1:11434/api/version' -TimeoutSec 2 | Out-Null; $up = $true } catch {} }
    }
    if (-not $up) { throw 'Ollama is not running. Open Ollama from the Start menu, then run this script again.' }
}
$ollama = if (Has 'ollama') { 'ollama' } else { $ollamaExe }
Run "download $($plan.Model)" { & $ollama pull $plan.Model; if ($LASTEXITCODE -ne 0) { throw 'model download failed' } }
foreach ($v in @(@{ Name = 'local-agent'; Ctx = $plan.Ctx }, @{ Name = 'local-agent-mcp'; Ctx = $plan.McpCtx })) {
    Run "create $($v.Name) ($($v.Ctx) context)" {
        $mf = Join-Path $env:TEMP "Modelfile.$($v.Name)"
        [IO.File]::WriteAllText($mf, "FROM $($plan.Model)`nPARAMETER num_ctx $($v.Ctx)`n")
        & $ollama create $v.Name -f $mf; Remove-Item $mf
    }
}

# ---------- 6. next steps ----------
Step 'Done. Next steps'
Write-Host '1. Open a NEW terminal (so the new settings load), then:'
Write-Host "      cd `"$Workspace`""
Write-Host '      opencode'
Write-Host '2. Edit the files in context\ with your own details (look for [BRACKETS]).'
if ($want['google']) { Write-Host '3. Google: follow "Google Docs, Sheets and Drive" in LOCAL-AI-SETUP-GUIDE.md, then save the JSON as ' $secret }
if ($want['finance']) { Write-Host "5. Finance: cd `"$Workspace\finance`", run opencode, press Tab until finance. Drop statements in finance\statements." }
if ($want['metricool']) { Write-Host '4. Metricool: run  opencode mcp auth metricool  and log in.' }
Write-Host 'Check MCP servers any time with:  opencode mcp list'
