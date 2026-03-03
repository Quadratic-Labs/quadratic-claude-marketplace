<#
.SYNOPSIS
    Semantic linter for anchor metadata. Emits structured JSON to stdout.

.DESCRIPTION
    Invokes parser.ps1 then validates:
      - No duplicate anchor names                    [error]
      - Every anchor has an 'intent' field           [warning]
      - All dependency references resolve            [error]
      - No dependency cycles                         [error]

.PARAMETER Path
    Root directory to scan. Defaults to the current directory.

.PARAMETER Extensions
    Comma-separated file extensions. Same defaults as parser.ps1.

.EXAMPLE
    pwsh .claude/skills/anchors/lint.ps1
    pwsh .claude/skills/anchors/lint.ps1 -Path ./src -Extensions "ts,js"
#>
[CmdletBinding()]
param(
    [string]$Path       = ".",
    [string]$Extensions = "py,ps1,ts,js,cs,go,java,rb,rs"
)

# ---------------------------------------------------------------------------
# Run parser
# ---------------------------------------------------------------------------
$parserScript = Join-Path $PSScriptRoot "parser.ps1"
$json         = & pwsh -NoProfile -File $parserScript -Path $Path -Extensions $Extensions
$data         = $json | ConvertFrom-Json
$anchors      = @($data.anchors)
$issues       = [System.Collections.ArrayList]::new()

function Add-Issue([string]$severity, [string]$rule, [string]$anchor,
                   [string]$file, [int]$startLine, [string]$message) {
    $null = $issues.Add([PSCustomObject]@{
        severity  = $severity
        rule      = $rule
        anchor    = $anchor
        file      = $file
        startLine = $startLine
        message   = $message
    })
}

# ---------------------------------------------------------------------------
# Helper: resolve a dependency name to matching anchors
# (exact match first, then prefix match)
# ---------------------------------------------------------------------------
function Resolve-Dep([string]$dep) {
    $exact = @($anchors | Where-Object { $_.anchor -eq $dep })
    if ($exact.Count -gt 0) { return $exact }
    return @($anchors | Where-Object { $_.anchor -like "$dep.*" })
}

# ---------------------------------------------------------------------------
# Rule: duplicate anchor names                               [error]
# ---------------------------------------------------------------------------
$byName = @{}
foreach ($a in $anchors) {
    if (-not $byName.ContainsKey($a.anchor)) { $byName[$a.anchor] = @() }
    $byName[$a.anchor] += $a
}
foreach ($name in $byName.Keys) {
    if ($byName[$name].Count -gt 1) {
        $first = $byName[$name][0]
        foreach ($dup in $byName[$name] | Select-Object -Skip 1) {
            Add-Issue 'error' 'duplicate-anchor' $name $dup.file $dup.start `
                "Duplicate of anchor already defined at $($first.file):$($first.start)"
        }
    }
}

# ---------------------------------------------------------------------------
# Rule: missing intent                                       [warning]
# ---------------------------------------------------------------------------
foreach ($a in $anchors) {
    if (-not $a.metadata.intent) {
        Add-Issue 'warning' 'missing-intent' $a.anchor $a.file $a.start `
            "No 'intent' field — add a one-line purpose statement"
    }
}

# ---------------------------------------------------------------------------
# Rule: unresolved dependencies                              [error]
# ---------------------------------------------------------------------------
foreach ($a in $anchors) {
    if (-not $a.metadata.dependencies) { continue }
    foreach ($dep in $a.metadata.dependencies) {
        if ((Resolve-Dep $dep).Count -eq 0) {
            Add-Issue 'error' 'unresolved-dependency' $a.anchor $a.file $a.start `
                "Dependency '$dep' does not match any anchor (no exact or prefix match)"
        }
    }
}

# ---------------------------------------------------------------------------
# Rule: dependency cycles                                    [error]
# DFS with white / gray / black colouring
# ---------------------------------------------------------------------------
$script:color    = @{}   # 0 = white, 1 = gray (on path), 2 = black (done)
$script:reported = @{}

foreach ($a in $anchors) { $script:color[$a.anchor] = 0 }

function Visit([string]$name, [string[]]$path) {
    $c = $script:color[$name]
    if ($null -eq $c -or $c -eq 2) { return }   # unknown or already done

    if ($c -eq 1) {
        # Back edge — extract the cycle segment from the current path
        $idx   = [array]::IndexOf($path, $name)
        $cycle = if ($idx -ge 0) { $path[$idx..($path.Length - 1)] + @($name) } `
                                 else { $path + @($name) }
        $key   = ($cycle | Sort-Object) -join ','
        if (-not $script:reported.ContainsKey($key)) {
            $script:reported[$key] = $true
            $a = $anchors | Where-Object { $_.anchor -eq $name } | Select-Object -First 1
            Add-Issue 'error' 'dependency-cycle' $name $a.file $a.start `
                "Dependency cycle: $($cycle -join ' → ')"
        }
        return
    }

    $script:color[$name] = 1   # gray — node is on the current DFS path

    $anchor = $anchors | Where-Object { $_.anchor -eq $name } | Select-Object -First 1
    if ($anchor -and $anchor.metadata.dependencies) {
        foreach ($dep in $anchor.metadata.dependencies) {
            foreach ($resolved in (Resolve-Dep $dep)) {
                Visit $resolved.anchor ($path + @($name))
            }
        }
    }

    $script:color[$name] = 2   # black — fully processed
}

foreach ($a in $anchors) {
    if ($script:color[$a.anchor] -eq 0) { Visit $a.anchor @() }
}

# ---------------------------------------------------------------------------
# Emit JSON
# ---------------------------------------------------------------------------
$errors   = @($issues | Where-Object { $_.severity -eq 'error'   })
$warnings = @($issues | Where-Object { $_.severity -eq 'warning' })

[PSCustomObject]@{
    summary = [PSCustomObject]@{
        anchors  = $anchors.Count
        errors   = $errors.Count
        warnings = $warnings.Count
    }
    issues = @($issues)
} | ConvertTo-Json -Depth 10
