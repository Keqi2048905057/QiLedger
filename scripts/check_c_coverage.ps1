#!/usr/bin/env pwsh
<#
  Ledger C/F class coverage checker (PHASE-00 / final acceptance)
  Verifies that every C-01..C-33 appears in the triage table and that
  F-01..F-08 appears in BOTH the triage table and the F-class mapping doc.
  ASCII-only so Windows PowerShell 5.1 parses it under any codepage.
#>
param(
    [string]$TriagePath = 'management/remediation/C_AND_F_CLASS_TRIAGE.md',
    [string]$MappingPath = 'management/reviews/phase-00/F_CLASS_MAPPING.md'
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrEmpty($Root)) { $Root = (Get-Location).Path }
$file = Join-Path $Root $TriagePath
$mapFile = Join-Path $Root $MappingPath

if (-not (Test-Path $file)) {
    Write-Host "MISSING: $file"
    exit 1
}
if (-not (Test-Path $mapFile)) {
    Write-Host "MISSING: $mapFile"
    exit 1
}
$text = Get-Content -Raw -Encoding UTF8 $file
$mapText = Get-Content -Raw -Encoding UTF8 $mapFile

function Test-Id([string]$body, [string]$id) {
    $pattern = '\|\s*\*{0,2}' + [regex]::Escape($id) + '\*{0,2}\s*\|'
    return ($body -match $pattern)
}

$cMissing = @()
foreach ($i in 1..33) {
    $id = 'C-{0:D2}' -f $i
    if (-not (Test-Id $text $id)) { $cMissing += $id }
}

$fMissingTriage = @()
$fMissingMap = @()
foreach ($i in 1..8) {
    $id = 'F-{0:D2}' -f $i
    if (-not (Test-Id $text $id)) { $fMissingTriage += $id }
    if (-not (Test-Id $mapText $id)) { $fMissingMap += $id }
}

# count C rows per classification
$rowsA = ([regex]::Matches($text, '(?m)^\|\s*\*{0,2}C-\d\d\*{0,2}\s*\|')).Count

Write-Host ("C-01..C-33 present: {0}" -f (33 - $cMissing.Count))
if ($cMissing.Count -gt 0) { Write-Host ("  missing: " + ($cMissing -join ',')) }
Write-Host ("F-01..F-08 present in triage: {0}" -f (8 - $fMissingTriage.Count))
if ($fMissingTriage.Count -gt 0) { Write-Host ("  missing: " + ($fMissingTriage -join ',')) }
Write-Host ("F-01..F-08 present in mapping: {0}" -f (8 - $fMissingMap.Count))
if ($fMissingMap.Count -gt 0) { Write-Host ("  missing: " + ($fMissingMap -join ',')) }
Write-Host ("C rows total in table: {0}" -f $rowsA)

if (($cMissing.Count + $fMissingTriage.Count + $fMissingMap.Count) -eq 0) {
    Write-Host 'RESULT: C/F COVERAGE COMPLETE'
    exit 0
}
Write-Host 'RESULT: COVERAGE INCOMPLETE'
exit 1