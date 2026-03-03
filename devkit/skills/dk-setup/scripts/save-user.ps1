# save-user.ps1 - Save DevKit user preferences

param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("beginner", "intermediate", "advanced")]
    [string]$Level,

    [string]$Name = ""
)

$configDir = Join-Path $HOME ".claude" "configs" "devkit"
$configPath = Join-Path $configDir "config.yaml"

# Create directory
if (-not (Test-Path $configDir)) {
    New-Item -ItemType Directory -Path $configDir -Force | Out-Null
}

# Get current date
$date = Get-Date -Format "yyyy-MM-dd"

# Determine preferences based on level
switch ($Level) {
    "beginner" {
        $verbose = "true"
        $hints = "true"
        $confirm = "true"
    }
    "intermediate" {
        $verbose = "false"
        $hints = "true"
        $confirm = "false"
    }
    "advanced" {
        $verbose = "false"
        $hints = "false"
        $confirm = "false"
    }
}

# Write config
$config = @"
# DevKit User Configuration
# Created: $date

user:
  name: "$Name"
  level: $Level
  initialized_at: "$date"

preferences:
  verbose_explanations: $verbose
  show_hints: $hints
  confirm_before_actions: $confirm

# Customize behavior per skill
skills:
  commit:
    auto_stage: false
  pr:
    auto_push: false
  release:
    require_confirmation: true
"@

$config | Out-File -FilePath $configPath -Encoding utf8 -Force

Write-Output "---SAVED---"
Write-Output "path: $configPath"
Write-Output "level: $Level"
Get-Content $configPath
