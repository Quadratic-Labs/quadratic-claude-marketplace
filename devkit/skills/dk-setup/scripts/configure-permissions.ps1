# configure-permissions.ps1 - Configure Claude Code permissions for skill scripts
# Adds Bash(pwsh *) to permissions.allow in the project's .claude/settings.local.json

param()

# Walk up from $PWD to find the nearest .claude directory
function Find-ClaudeDir {
    $dir = $PWD.Path
    while ($dir) {
        $claudeDir = Join-Path $dir ".claude"
        if (Test-Path $claudeDir -PathType Container) {
            return $claudeDir
        }
        $parent = Split-Path $dir -Parent
        if ($parent -eq $dir) { break }
        $dir = $parent
    }
    return $null
}

$claudeDir = Find-ClaudeDir
if (-not $claudeDir) {
    Write-Output "---ERROR---"
    Write-Output "message: Could not find a .claude directory in $($PWD.Path) or any parent"
    exit 1
}

$settingsPath = Join-Path $claudeDir "settings.local.json"

# Read existing settings or start with an empty structure
$settings = [PSCustomObject]@{
    permissions = [PSCustomObject]@{
        allow = @()
    }
}

if (Test-Path $settingsPath) {
    try {
        $raw = Get-Content $settingsPath -Raw
        $settings = $raw | ConvertFrom-Json
    } catch {
        Write-Output "---ERROR---"
        Write-Output "message: Failed to parse $settingsPath : $_"
        exit 1
    }
}

# Ensure permissions object exists
if (-not $settings.PSObject.Properties['permissions']) {
    $settings | Add-Member -NotePropertyName 'permissions' -NotePropertyValue ([PSCustomObject]@{ allow = @() })
}
if (-not $settings.permissions.PSObject.Properties['allow']) {
    $settings.permissions | Add-Member -NotePropertyName 'allow' -NotePropertyValue @() -Force
}

# Entries required for each skill script - one entry per known .ps1 file
$required = @(
    'Bash(pwsh *skills/dk-setup/scripts/check-user.ps1*)',
    'Bash(pwsh *skills/dk-setup/scripts/save-user.ps1*)',
    'Bash(pwsh *skills/dk-setup/scripts/configure-permissions.ps1*)',
    'Bash(pwsh *skills/dk-commit/scripts/pre-checks.ps1*)',
    'Bash(pwsh *skills/dk-pr/scripts/pre-checks.ps1*)',
    'Bash(pwsh *skills/dk-release/scripts/check-milestone.ps1*)',
    'Bash(pwsh *skills/dk-release/scripts/create-release.ps1*)',
    'Bash(pwsh *skills/anchors/lint.ps1*)',
    'Bash(pwsh *skills/anchors/parser.ps1*)'
)

$current = @($settings.permissions.allow)
$added = @()

foreach ($entry in $required) {
    if ($current -notcontains $entry) {
        $current += $entry
        $added += $entry
    }
}

$settings.permissions.allow = $current

# Write back as formatted JSON
$json = $settings | ConvertTo-Json -Depth 10
$json | Out-File -FilePath $settingsPath -Encoding utf8 -Force

Write-Output "---RESULT---"
Write-Output "settings_path: $settingsPath"
if ($added.Count -gt 0) {
    Write-Output "status: updated"
    Write-Output "added: $($added -join ', ')"
} else {
    Write-Output "status: already_configured"
}
