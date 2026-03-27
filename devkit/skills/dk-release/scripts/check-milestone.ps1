# check-milestone.ps1 - Check GitHub milestone status for release

param(
    [Parameter(Mandatory=$true)]
    [string]$MilestoneTitle
)

# Check if gh CLI is available
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    Write-Error "GitHub CLI (gh) is not installed"
    exit 1
}

# Get repository info
$repo = gh repo view --json nameWithOwner -q .nameWithOwner 2>$null
if (-not $repo) {
    Write-Error "Could not determine repository"
    exit 1
}

Write-Output "Checking milestone: $MilestoneTitle in $repo"
Write-Output ""

# Get milestone data
$milestoneData = gh api "repos/$repo/milestones" --jq ".[] | select(.title == `"$MilestoneTitle`")" 2>$null

if (-not $milestoneData) {
    Write-Output "Warning: Milestone '$MilestoneTitle' not found"
    exit 1
}

# Parse milestone data
$milestone = $milestoneData | ConvertFrom-Json
$milestoneNumber = $milestone.number
$openIssues = $milestone.open_issues
$closedIssues = $milestone.closed_issues
$state = $milestone.state

Write-Output "Milestone: $MilestoneTitle (#$milestoneNumber)"
Write-Output "State: $state"
Write-Output "Open issues: $openIssues"
Write-Output "Closed issues: $closedIssues"
Write-Output ""

if ($openIssues -gt 0) {
    Write-Output "WARNING: Milestone has $openIssues open issue(s)"
    Write-Output ""
    Write-Output "Open issues:"
    gh issue list --milestone $MilestoneTitle --state open --json number,title,state,url --template '{{range .}}  #{{.number}} [{{.state}}] {{.title}}
    {{.url}}
{{end}}'
    exit 1
}

Write-Output "Milestone is complete - all issues closed"
exit 0
