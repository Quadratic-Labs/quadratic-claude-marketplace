# check-user.ps1 - Check DevKit user configuration
# Returns user status and preferences

param()

$configDir = Join-Path $HOME ".claude" "configs" "devkit"
$configPath = Join-Path $configDir "config.yaml"

# Get git user info
$gitUser = ""
$gitEmail = ""
try {
    $gitUser = git config --global user.name 2>$null
    $gitEmail = git config --global user.email 2>$null
} catch {}

# Get configured user experience
# Level in save-user.ps1

# Output
Write-Output "---STATUS---"
if (Test-Path $configPath) {
    Write-Output "first_run: false"
} else {
    Write-Output "first_run: true"
}
Write-Output "config_path: $configPath"

Write-Output "---GIT_USER---"
Write-Output "name: $gitUser"
Write-Output "email: $gitEmail"

Write-Output "---CONFIG---"
if (Test-Path $configPath) {
    Get-Content $configPath
} else {
    Write-Output "# No config found"
}
