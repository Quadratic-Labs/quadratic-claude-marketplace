# pre-checks.ps1 - Commit pre-checks
# Gathers git state and outputs JSON for Claude to analyze

param(
    [string]$ConfigFile = ""
)

# Resolve config file path
if (-not $ConfigFile) {
    $ConfigFile = Join-Path $PSScriptRoot ".." "commit.yaml"
}

# Check if in a git repository
$inGitRepo = git rev-parse --is-inside-work-tree 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Output '{"error": "Not a git repository"}'
    exit 1
}

# Get current branch
$currentBranch = git branch --show-current 2>$null
if (-not $currentBranch) { $currentBranch = "HEAD" }

# Get default branch
$defaultBranch = "main"
try {
    $ref = git symbolic-ref refs/remotes/origin/HEAD 2>$null
    if ($ref) {
        $defaultBranch = $ref -replace '^refs/remotes/origin/', ''
    }
} catch {}

# Get staged files
$stagedFiles = @(git diff --cached --name-only 2>$null | Where-Object { $_ })
$stagedCount = $stagedFiles.Count

# Get unstaged modified files
$unstagedFiles = @(git diff --name-only 2>$null | Where-Object { $_ })

# Get untracked files
$untrackedFiles = @(git ls-files --others --exclude-standard 2>$null | Where-Object { $_ })

# Check for merge conflicts
$conflicts = @(git diff --name-only --diff-filter=U 2>$null | Where-Object { $_ })

# Check large staged files
$largeFiles = @()
if ($stagedCount -gt 0) {
    foreach ($file in $stagedFiles) {
        if (Test-Path $file) {
            $sizeKb = [math]::Round((Get-Item $file).Length / 1024)
            if ($sizeKb -gt 100) {
                $largeFiles += @{ file = $file; size_kb = $sizeKb }
            }
        }
    }
}

# Working tree status
$porcelain = @(git status --porcelain 2>$null | Where-Object { $_ })
$worktreeStatus = if ($porcelain.Count -eq 0) { "clean" } else { "dirty" }

# Ahead/behind remote
$ahead = 0
$behind = 0
try {
    $upstream = git rev-parse --abbrev-ref '@{upstream}' 2>$null
    if ($upstream) {
        $ahead = [int](git rev-list --count '@{upstream}..HEAD' 2>$null)
        $behind = [int](git rev-list --count 'HEAD..@{upstream}' 2>$null)
    }
} catch {}

# Last commit info
$lastCommitHash = git rev-parse --short HEAD 2>$null
$lastCommitMsg = git log -1 --pretty=%s 2>$null

# Protected branches from config
$protectedBranches = @("main", "master")
if (Test-Path $ConfigFile) {
    $configContent = Get-Content $ConfigFile -Raw -ErrorAction SilentlyContinue
    if ($configContent -match 'protected:\s*\[([^\]]+)\]') {
        $protectedBranches = $Matches[1] -split ',' | ForEach-Object { $_.Trim() }
    }
}

$isProtected = $protectedBranches -contains $currentBranch

# Build output object
$output = @{
    current_branch      = $currentBranch
    default_branch      = $defaultBranch
    is_protected_branch = $isProtected
    protected_branches  = $protectedBranches
    staged_files        = $stagedFiles
    staged_count        = $stagedCount
    unstaged_files      = $unstagedFiles
    untracked_files     = $untrackedFiles
    conflicts           = $conflicts
    large_files         = $largeFiles
    worktree_status     = $worktreeStatus
    remote              = @{
        ahead  = $ahead
        behind = $behind
    }
    last_commit         = @{
        hash    = "$lastCommitHash"
        message = "$lastCommitMsg"
    }
}

$output | ConvertTo-Json -Depth 3 -Compress
