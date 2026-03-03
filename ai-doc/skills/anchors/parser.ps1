<#
.SYNOPSIS
    Parse anchor region blocks from source files and emit structured JSON to stdout.

.PARAMETER Path
    Root directory to scan. Defaults to the current directory.

.PARAMETER Extensions
    Comma-separated list of file extensions to scan (without leading dot).
    Defaults to: py,ps1,ts,js,cs,go,java,rb,rs

.EXAMPLE
    pwsh parser.ps1
    pwsh parser.ps1 -Path ./src -Extensions "ts,js"
#>
[CmdletBinding()]
param(
    [string]$Path       = ".",
    [string]$Extensions = "py,ps1,ts,js,cs,go,java,rb,rs"
)

# ---------------------------------------------------------------------------
# Lightweight YAML parser — handles the subset used in anchor blocks:
#   scalar keys, list values (- item), and block scalars (| or >).
# No external module required.
# ---------------------------------------------------------------------------
function ConvertFrom-AnchorYaml {
    param([string[]]$Lines)

    $result     = [ordered]@{}
    $currentKey = $null
    $mode       = $null   # 'list' | 'folded' (>) | 'literal' (|)

    function FlushBlock {
        if ($null -eq $script:mode -or $null -eq $script:currentKey) { return }
        if ($script:mode -eq 'folded') {
            $script:result[$script:currentKey] = ($script:result[$script:currentKey] -join ' ').Trim()
        } elseif ($script:mode -eq 'literal') {
            $script:result[$script:currentKey] = ($script:result[$script:currentKey] -join "`n").Trim()
        }
    }

    foreach ($line in $Lines) {
        if ($line -match '^([\w-]+):\s*(.*)$') {
            FlushBlock
            $key = $Matches[1]
            $val = $Matches[2].Trim()

            switch ($val) {
                ''  { $result[$key] = @();  $currentKey = $key; $mode = 'list'    }
                '>' { $result[$key] = @();  $currentKey = $key; $mode = 'folded'  }
                '|' { $result[$key] = @();  $currentKey = $key; $mode = 'literal' }
                default { $result[$key] = $val; $currentKey = $key; $mode = $null }
            }
        } elseif ($mode -eq 'list' -and $line -match '^\s+-\s+(.+)$') {
            $result[$currentKey] = @($result[$currentKey]) + @($Matches[1].Trim())
        } elseif ($mode -in @('folded', 'literal') -and $line -match '^\s+\S') {
            $result[$currentKey] = @($result[$currentKey]) + @($line.Trim())
        }
    }

    FlushBlock
    return $result
}

# ---------------------------------------------------------------------------
# Main scan
# ---------------------------------------------------------------------------
$extList = $Extensions -split '\s*,\s*' |
    ForEach-Object { $_.TrimStart('.').Trim() } |
    Where-Object { $_ -ne '' }

$anchors     = [System.Collections.ArrayList]::new()
$parseErrors = [System.Collections.ArrayList]::new()

Get-ChildItem -Path $Path -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $extList -contains $_.Extension.TrimStart('.') } |
    Sort-Object FullName |
    ForEach-Object {

    $filePath = $_.FullName
    $lines    = @(Get-Content $filePath -Encoding UTF8 -ErrorAction SilentlyContinue)
    if ($lines.Count -eq 0) { return }

    for ($i = 0; $i -lt $lines.Count; $i++) {

        # Match: # region @Name  or  // region @Name  or  -- region @Name
        # Only names starting with '@' are anchors; plain region blocks are ignored (used for folding only).
        if ($lines[$i] -notmatch '^(?<cmt>#|//|--)\s*region\s+(?<name>@\S.*)$') { continue }

        $comment    = $Matches['cmt']
        $name       = $Matches['name'].Trim()
        $startLine  = $i + 1          # 1-based
        $metadata   = [ordered]@{}
        $anchorErr  = $null

        $escapedCmt = [regex]::Escape($comment)

        # Advance past the `region` line
        $i++

        # ------------------------------------------------------------------
        # Optional YAML block:  comment ---  ...  comment ---
        # ------------------------------------------------------------------
        if ($i -lt $lines.Count -and $lines[$i] -match "^${escapedCmt}\s*---\s*$") {
            $i++
            $yamlLines = [System.Collections.Generic.List[string]]::new()

            while ($i -lt $lines.Count -and $lines[$i] -notmatch "^${escapedCmt}\s*---\s*$") {
                # Strip the leading comment character (and one optional space)
                $stripped = $lines[$i] -replace "^${escapedCmt} ?", ''
                $yamlLines.Add($stripped)
                $i++
            }

            if ($i -ge $lines.Count) {
                $anchorErr = "Unclosed YAML block — missing closing '$comment ---'"
            } else {
                $i++   # skip closing ---
                try {
                    $metadata = ConvertFrom-AnchorYaml -Lines $yamlLines
                } catch {
                    $anchorErr = "YAML parse error: $($_.Exception.Message)"
                }
            }
        }

        # ------------------------------------------------------------------
        # Find the matching endregion
        # ------------------------------------------------------------------
        while ($i -lt $lines.Count -and $lines[$i] -notmatch '^(?:#|//|--)\s*endregion\b') {
            $i++
        }

        if ($i -ge $lines.Count) {
            $endLine  = $lines.Count
            $missingMsg = "Missing endregion for anchor '$name'"
            $anchorErr  = if ($anchorErr) { "$anchorErr; $missingMsg" } else { $missingMsg }
        } else {
            $endLine = $i + 1   # 1-based, points to the endregion line itself
        }

        # ------------------------------------------------------------------
        # Record error (if any)
        # ------------------------------------------------------------------
        if ($anchorErr) {
            $null = $parseErrors.Add([PSCustomObject]@{
                file      = $filePath
                anchor    = $name
                startLine = $startLine
                error     = $anchorErr
            })
        }

        # ------------------------------------------------------------------
        # Record anchor
        # ------------------------------------------------------------------
        $null = $anchors.Add([PSCustomObject]@{
            anchor   = $name
            file     = $filePath
            start    = $startLine
            end      = $endLine
            metadata = $metadata
        })
    }
}

# ---------------------------------------------------------------------------
# Emit JSON to stdout
# ---------------------------------------------------------------------------
[PSCustomObject]@{
    anchors = @($anchors)
    errors  = @($parseErrors)
} | ConvertTo-Json -Depth 10
