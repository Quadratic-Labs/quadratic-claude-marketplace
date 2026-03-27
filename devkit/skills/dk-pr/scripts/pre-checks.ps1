# pre-checks.ps1 - PR pre-checks
# Gathers git/gh state for Claude to analyze
# Outputs JSON header + sections

param()

# Check if in a git repository
$inGitRepo = git rev-parse --is-inside-work-tree 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Output '{"error": "Not a git repository"}'
    exit 1
}

# Check dependencies
$ghAvailable = if (Get-Command gh -ErrorAction SilentlyContinue) { "true" } else { "false" }

# Current branch
$currentBranch = git branch --show-current 2>$null
if (-not $currentBranch) {
    Write-Output '{"error": "Not on a branch (detached HEAD)"}'
    exit 1
}

# Detect base branch (prefer main over master)
$baseBranch = ""
$mainRef = git show-ref --quiet refs/remotes/origin/main 2>$null
if ($LASTEXITCODE -eq 0) {
    $baseBranch = "main"
} else {
    $masterRef = git show-ref --quiet refs/remotes/origin/master 2>$null
    if ($LASTEXITCODE -eq 0) {
        $baseBranch = "master"
    }
}

# Remote tracking
$remoteRef = git show-ref --quiet "refs/remotes/origin/$currentBranch" 2>$null
$remoteExists = if ($LASTEXITCODE -eq 0) { "true" } else { "false" }

# Ahead/behind base
$behind = 0
$ahead = 0
if ($baseBranch) {
    git fetch origin $baseBranch --quiet 2>$null
    try {
        $behind = [int](git rev-list --count "HEAD..origin/$baseBranch" 2>$null)
    } catch { $behind = 0 }
    try {
        $ahead = [int](git rev-list --count "origin/$baseBranch..HEAD" 2>$null)
    } catch { $ahead = 0 }
}

# Commits since base
$commits = ""
if ($baseBranch -and $ahead -gt 0) {
    $commits = git log "origin/$baseBranch..HEAD" --pretty=format:'%h|%s' 2>$null | Select-Object -First 50
    $commits = $commits -join "`n"
}

# Changed files
$changedFiles = ""
if ($baseBranch) {
    $changedFiles = git diff --name-only "origin/$baseBranch..HEAD" 2>$null
    if ($changedFiles -is [array]) {
        $changedFiles = $changedFiles -join "`n"
    }
}

# Diff stats
$stats = git diff --shortstat "origin/$baseBranch..HEAD" 2>$null

# Existing PR
$existingPr = ""
if ($ghAvailable -eq "true") {
    try {
        $existingPr = gh pr view --json number,url,title,state 2>$null
    } catch {}
}

# Output
$header = @{
    branch        = $currentBranch
    base          = $baseBranch
    remote_exists = ($remoteExists -eq "true")
    behind        = $behind
    ahead         = $ahead
    gh_available  = ($ghAvailable -eq "true")
} | ConvertTo-Json -Compress

Write-Output $header
Write-Output "---COMMITS---"
Write-Output $commits
Write-Output "---FILES---"
Write-Output $changedFiles
Write-Output "---STATS---"
Write-Output $stats
Write-Output "---EXISTING_PR---"
Write-Output $existingPr
