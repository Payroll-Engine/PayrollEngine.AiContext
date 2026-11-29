<#
.SYNOPSIS
    Closes the [Unreleased] section of CHANGELOG.md for a release.

.DESCRIPTION
    Renames [Unreleased] to [<version>] - <date>, inserts a new empty
    [Unreleased] section and updates the compare and release links.
    Stops when [Unreleased] has no entries or the version already exists.

.PARAMETER Version
    Release version (major.minor.patch[-prerelease]).

.PARAMETER Date
    Release date. Default: today (yyyy-MM-dd).

.EXAMPLE
    .\Update-Changelog.ps1 -Version 1.3.1
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$Version,
    [string]$Date = (Get-Date -Format 'yyyy-MM-dd')
)

$ErrorActionPreference = 'Stop'

if ($Version -notmatch '^\d+\.\d+\.\d+(-[0-9A-Za-z.-]+)?$') {
    throw "Invalid version '$Version' (expected major.minor.patch[-prerelease])"
}

$changelog = Join-Path (Split-Path $PSScriptRoot -Parent) 'CHANGELOG.md'
$text = [System.IO.File]::ReadAllText($changelog)
if ([string]::IsNullOrWhiteSpace($text)) {
    throw "CHANGELOG is empty: $changelog"
}
$newLine = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
$lines = New-Object System.Collections.Generic.List[string]
$lines.AddRange([string[]]($text -split "`r?`n"))

# release section
if (@($lines | Where-Object { $_.StartsWith("## [$Version]") }).Count -gt 0) {
    throw "CHANGELOG already contains a section [$Version]"
}
$unreleased = $lines.IndexOf('## [Unreleased]')
if ($unreleased -lt 0) {
    throw 'CHANGELOG has no section [Unreleased]'
}
$hasEntries = $false
for ($i = $unreleased + 1; $i -lt $lines.Count; $i++) {
    if ($lines[$i].StartsWith('## [') -or $lines[$i].StartsWith('---')) { break }
    if ($lines[$i] -match '^\s*-\s+\S') { $hasEntries = $true; break }
}
if (-not $hasEntries) {
    throw 'CHANGELOG section [Unreleased] has no entries'
}
$lines.InsertRange($unreleased + 1, [string[]]@('', "## [$Version] - $Date"))

# links
$linkIndex = -1
for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^\[Unreleased\]:\s*(\S+)/compare/\S+\.\.\.HEAD\s*$') {
        $linkIndex = $i
        $baseUrl = $Matches[1]
        break
    }
}
if ($linkIndex -lt 0) {
    throw 'CHANGELOG has no [Unreleased] compare link'
}
$lines[$linkIndex] = "[Unreleased]: $baseUrl/compare/v$Version...HEAD"
$lines.Insert($linkIndex + 1, "[$Version]: $baseUrl/releases/tag/v$Version")

[System.IO.File]::WriteAllText($changelog, [string]::Join($newLine, $lines), (New-Object System.Text.UTF8Encoding($false)))
Write-Host "CHANGELOG: [Unreleased] -> [$Version] - $Date"
