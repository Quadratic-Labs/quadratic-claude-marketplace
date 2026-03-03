# create-release.ps1 - Create release branch and tag

param(
    [Parameter(Mandatory=$true)]
    [string]$Version,

    [string]$ConfigFile = ""
)

# Resolve config file path
if (-not $ConfigFile) {
    $ConfigFile = Join-Path $PSScriptRoot ".." "release.yaml"
}

# Remove 'v' prefix if present for processing
$versionNum = $Version -replace '^v', ''

# Read config
if (-not (Test-Path $ConfigFile)) {
    Write-Error "Config file not found: $ConfigFile"
    exit 1
}

$configContent = Get-Content $ConfigFile -Raw

# Extract patterns from config
$defaultBranch = "main"
if ($configContent -match 'default_branch:\s*(\S+)') {
    $defaultBranch = $Matches[1]
}

$branchPattern = "release/{version}"
if ($configContent -match 'release_branch_pattern:\s*"?([^"\n]+)"?') {
    $branchPattern = $Matches[1].Trim()
}

$tagPattern = "v{version}"
if ($configContent -match 'tag_pattern:\s*"?([^"\n]+)"?') {
    $tagPattern = $Matches[1].Trim()
}

$requireClean = $true
if ($configContent -match 'require_clean_worktree:\s*(\w+)') {
    $requireClean = $Matches[1] -eq "true"
}

$requireUpdate = $true
if ($configContent -match 'require_up_to_date_main:\s*(\w+)') {
    $requireUpdate = $Matches[1] -eq "true"
}

# Replace {version} placeholder
$releaseBranch = $branchPattern -replace '\{version\}', $versionNum
$releaseTag = $tagPattern -replace '\{version\}', $versionNum

Write-Output "Creating release:"
Write-Output "  Branch: $releaseBranch"
Write-Output "  Tag: $releaseTag"
Write-Output ""

# Check if working tree is clean
if ($requireClean) {
    $diffIndex = git diff-index --quiet HEAD -- 2>$null
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Working tree is not clean. Commit or stash changes first."
        git status --short
        exit 1
    }
    Write-Output "Working tree is clean"
}

# Check if on default branch
$currentBranch = git branch --show-current
if ($currentBranch -ne $defaultBranch) {
    Write-Output "Warning: Not on $defaultBranch branch (currently on $currentBranch)"
}

# Check if up to date
if ($requireUpdate) {
    Write-Output "Fetching latest changes..."
    git fetch origin $defaultBranch 2>$null

    $local = git rev-parse '@' 2>$null
    $remote = git rev-parse '@{u}' 2>$null

    if ($remote -and $local -ne $remote) {
        Write-Error "$defaultBranch is not up to date with remote"
        exit 1
    }
    Write-Output "Branch is up to date"
}

# Create release branch
Write-Output ""
Write-Output "Creating release branch: $releaseBranch"
git checkout -b $releaseBranch
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to create release branch"
    exit 1
}

# Create tag
Write-Output "Creating tag: $releaseTag"
git tag -a $releaseTag -m "Release $versionNum"
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to create tag"
    exit 1
}

Write-Output ""
Write-Output "Release branch and tag created successfully"
Write-Output ""
Write-Output "Next steps:"
Write-Output "  1. Push branch: git push -u origin $releaseBranch"
Write-Output "  2. Push tag: git push origin $releaseTag"
Write-Output "  3. Monitor CI/CD pipeline"
