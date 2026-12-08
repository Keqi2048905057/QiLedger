#Requires -Version 5.1
<#
    PHASE-00 traceability checker (final acceptance)
    Read-only. Verifies the F-class mapping, archive declaration, decision log,
    open questions, phase status and PHASE-01 gate.
    ASCII-only so Windows PowerShell 5.1 parses it under any codepage.
#>
[CmdletBinding()]
param(
    [string]$OutputPath
)

$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrEmpty($Root)) { $Root = (Get-Location).Path }
Set-Location $Root

$script:results = New-Object System.Collections.Generic.List[object]
function Add-Check {
    param([string]$Item, [bool]$Pass, [string]$Detail = '')
    $script:results.Add([pscustomobject]@{ Item = $Item; Pass = $Pass; Detail = $Detail })
}
function Get-Text([string]$rel) {
    $p = Join-Path $Root $rel
    if (-not (Test-Path $p)) { return $null }
    return (Get-Content -Raw -Encoding UTF8 $p)
}

$archiveDir = Join-Path $Root 'management/reviews/phase-00'
$archiveText = Get-Text 'management/reviews/phase-00/ARCHIVE_INDEX.md'
$mappingText = Get-Text 'management/reviews/phase-00/F_CLASS_MAPPING.md'
$triageText = Get-Text 'management/remediation/C_AND_F_CLASS_TRIAGE.md'
$decisionText = Get-Text 'management/DECISION_LOG.md'
$oqText = Get-Text 'docs/OPEN_QUESTIONS.md'
$statusText = Get-Text 'management/PHASE_STATUS.md'
$acceptText = Get-Text 'management/PHASE00_FINAL_ACCEPTANCE.md'

# 1. archive directory + index
Add-Check 'archive directory exists' (Test-Path $archiveDir) $archiveDir
Add-Check 'archive index exists' ($null -ne $archiveText) 'ARCHIVE_INDEX.md'

# 2. original report: either declared MISSING, or present with SHA-256 recorded
$orig = @()
if (Test-Path $archiveDir) {
    $orig = @(Get-ChildItem $archiveDir -File | Where-Object { $_.Name -like 'PHASE00_REVIEW_ORIGINAL.*' })
}
if ($orig.Count -eq 0) {
    $declared = ($null -ne $archiveText) -and ($archiveText -match 'MISSING')
    Add-Check 'original absent, archive declares MISSING' $declared 'no fabricated original'
} else {
    $hasHash = ($null -ne $archiveText) -and ($archiveText -match '[0-9a-fA-F]{64}')
    Add-Check 'original present, SHA-256 recorded' $hasHash ("files=" + $orig.Count)
}

# 3. F-class mapping completeness (F-01..F-08)
function Test-Id([string]$body, [string]$id) {
    if ($null -eq $body) { return $false }
    $pattern = '\|\s*\*{0,2}' + [regex]::Escape($id) + '\*{0,2}\s*\|'
    return ($body -match $pattern)
}
$fShift = @()
foreach ($i in 1..8) {
    $id = 'F-{0:D2}' -f $i
    if (-not (Test-Id $mappingText $id)) { $fShift += $id }
}
Add-Check 'mapping contains F-01..F-08' ($fShift.Count -eq 0) ("missing=" + ($fShift -join ','))
Add-Check 'mapping also present in triage table' ($null -ne $triageText -and (Test-Id $triageText 'F-08')) 'F-08 reserved row'

# 4. F-07/F-08 must be explicitly unverified, never fabricated
$pending = ([regex]::Matches($mappingText, 'UNMAPPED_PENDING_ORIGINAL')).Count
Add-Check 'F-07/F-08 marked UNMAPPED_PENDING_ORIGINAL' ($pending -ge 2) "count=$pending"

# 5. six registered F items keep a real landing anchor
$landings = @(
    @{ Id = 'F-01'; File = 'prompts/04_API_SYNC_DESIGN.md'; Token = 'OpenAPI' },
    @{ Id = 'F-02'; File = 'prompts/08_ACCOUNTING_ENGINE.md'; Token = 'T-08-15' },
    @{ Id = 'F-03'; File = 'prompts/06_PROJECT_SCAFFOLD.md'; Token = 'check_deps.py' },
    @{ Id = 'F-04'; File = 'prompts/09_LOCAL_DATABASE.md'; Token = 'T-09-19' },
    @{ Id = 'F-05'; File = 'prompts/18_RELEASE_DEPLOYMENT.md'; Token = 'T-18-9' },
    @{ Id = 'F-06'; File = 'prompts/17_INTEGRATION_TESTING.md'; Token = 'T-17-4' }
)
$landingBad = @()
foreach ($l in $landings) {
    $t = Get-Text $l.File
    if (($null -eq $t) -or ($t -notmatch [regex]::Escape($l.Token))) { $landingBad += $l.Id }
}
Add-Check 'F-01..F-06 landing anchors exist' ($landingBad.Count -eq 0) ("missing=" + ($landingBad -join ','))

# 6. phase status: PHASE-00 COMPLETED, PHASE-01 NOT_STARTED
$p00 = ($statusText -split "`n" | Where-Object { $_ -match '^\|\s*PHASE-00\s*\|' } | Select-Object -First 1)
$p01 = ($statusText -split "`n" | Where-Object { $_ -match '^\|\s*PHASE-01\s*\|' } | Select-Object -First 1)
$p06 = ($statusText -split "`n" | Where-Object { $_ -match '^\|\s*PHASE-06\s*\|' } | Select-Object -First 1)
Add-Check 'PHASE-00 is COMPLETED' ($p00 -and ($p00 -match 'COMPLETED') -and ($p00 -notmatch 'REVIEW_REQUIRED')) 'status row'
# PHASE-01 gate was "NOT_STARTED" until the initiator authorized PHASE-01 (2026-12-08 20:10).
# After authorization it must be IN_PROGRESS or REVIEW_REQUIRED (never COMPLETED by an Agent).
Add-Check 'PHASE-01 gate respected (started only by initiator)' ($p01 -and ($p01 -match 'REVIEW_REQUIRED|IN_PROGRESS')) 'status row: authorized start only'
Add-Check 'PHASE-06 keeps D-03 hard gate' ($p06 -and ($p06 -match 'D-03')) 'status row'

# 7. decisions D-01..D-11 + final acceptance entries DL-18..DL-21
$dMissing = @()
foreach ($i in 1..11) {
    $id = 'D-{0:D2}' -f $i
    if (-not (Test-Id $decisionText $id)) { $dMissing += $id }
}
Add-Check 'DECISION_LOG has D-01..D-11' ($dMissing.Count -eq 0) ("missing=" + ($dMissing -join ','))
$dlMissing = @()
foreach ($i in 18..21) {
    $id = 'DL-{0:D2}' -f $i
    if (-not (Test-Id $decisionText $id)) { $dlMissing += $id }
}
Add-Check 'DECISION_LOG has DL-18..DL-21' ($dlMissing.Count -eq 0) ("missing=" + ($dlMissing -join ','))

# 8. open questions: D-03 gate + traceability items
$q08 = ($oqText -split "`n" | Where-Object { $_ -match '^\|\s*\*{0,2}Q-08' } | Select-Object -First 1)
Add-Check 'Q-08 keeps PHASE-06 gate' ($q08 -and ($q08 -match 'PHASE-06')) 'open question row'
Add-Check 'Q-21 archival item registered' (Test-Id $oqText 'Q-21') 'open question row'
Add-Check 'Q-22 F-07/F-08 item registered' (Test-Id $oqText 'Q-22') 'open question row'

# 9. acceptance record
Add-Check 'final acceptance document exists' ($null -ne $acceptText) 'PHASE00_FINAL_ACCEPTANCE.md'
Add-Check 'acceptance records COMPLETED and PHASE-01' ($acceptText -and ($acceptText -match 'COMPLETED') -and ($acceptText -match 'PHASE-01')) 'content'

# ---------- output ----------
$total = $script:results.Count
$passed = @($script:results | Where-Object { $_.Pass }).Count
$failed = $total - $passed

$n = 0
foreach ($r in $script:results) {
    $n++
    $flag = if ($r.Pass) { 'PASS' } else { 'FAIL' }
    Write-Host ("[{0}] {1}. {2} ({3})" -f $flag, $n, $r.Item, $r.Detail)
}
Write-Host ''
Write-Host (" PHASE-00 trace: {0} / {1} passed" -f $passed, $total)
if ($failed -eq 0) {
    Write-Host 'RESULT: TRACEABILITY COMPLETE'
} else {
    Write-Host ("RESULT: {0} CHECK(S) FAILED" -f $failed)
}

if ($OutputPath) {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('| # | Item | Result | Detail |')
    [void]$sb.AppendLine('| --- | --- | --- | --- |')
    $n = 0
    foreach ($r in $script:results) {
        $n++
        $icon = if ($r.Pass) { 'PASS' } else { '**FAIL**' }
        [void]$sb.AppendLine(("| {0} | {1} | {2} | {3} |" -f $n, $r.Item, $icon, ($r.Detail -replace '\|', '/')))
    }
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine(("**Total: {0} / {1} passed, {2} failed**" -f $passed, $total, $failed))
    $outFull = Join-Path $Root $OutputPath
    $outDir = Split-Path -Parent $outFull
    if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
    Set-Content -Path $outFull -Value $sb.ToString() -Encoding UTF8
    Write-Host ("report: {0}" -f $outFull)
}

if ($failed -gt 0) { exit 1 }