#!/usr/bin/env pwsh
<#
  Ledger C/F class coverage checker (PHASE-00-R1)
  Verifies that every C-01..C-33 and F-01..F-06 appears in the triage table.
  ASCII-only so Windows PowerShell 5.1 parses it under any codepage.
#>
param([string]$TriagePath = 'management/remediation/C_AND_F_CLASS_TRIAGE.md')

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrEmpty($Root)) { $Root = (Get-Location).Path }
$file = Join-Path $Root $TriagePath

if (-not (Test-Path $file)) {
    Write-Host "MISSING: $file"
    exit 1
}
$text = Get-Content -Raw -Encoding UTF8 $file

$cMissing = @()
foreach ($i in 1..33) {
    $id = 'C-{0:D2}' -f $i
    if ($text -notmatch [regex]::Escape("| $id |")) { $cMissing += $id }
}
$fMissing = @()
foreach ($i in 1..6) {
    $id = 'F-{0:D2}' -f $i
    if ($text -notmatch [regex]::Escape("| $id |")) { $fMissing += $id }
}

# count rows per classification
$classA = ([regex]::Matches($text, '(?m)^\| C-\d\d \|.*?\| A \|')).Count
$rowsA = ([regex]::Matches($text, '(?m)^\| C-\d\d \|')).Count

Write-Host ("C-01..C-33 present: {0}" -f (33 - $cMissing.Count))
if ($cMissing.Count -gt 0) { Write-Host ("  missing: " + ($cMissing -join ',')) }
Write-Host ("F-01..F-06 present: {0}" -f (6 - $fMissing.Count))
if ($fMissing.Count -gt 0) { Write-Host ("  missing: " + ($fMissing -join ',')) }
Write-Host ("C rows total in table: {0}" -f $rowsA)

if (($cMissing.Count + $fMissing.Count) -eq 0) {
    Write-Host 'RESULT: C/F COVERAGE COMPLETE'
    exit 0
}
Write-Host 'RESULT: COVERAGE INCOMPLETE'
exit 1