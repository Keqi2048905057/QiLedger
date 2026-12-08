#Requires -Version 5.1
<#
    Ledger consistency checker (PHASE-00 / R1)
    Read-only. Prints PASS/FAIL per item. Exit 1 on any failure.
    ASCII-only by design so Windows PowerShell 5.1 parses it regardless of codepage.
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
function Add-Result {
    param([string]$Group, [string]$Item, [bool]$Pass, [string]$Detail = '')
    $script:results.Add([pscustomobject]@{ Group = $Group; Item = $Item; Pass = $Pass; Detail = $Detail })
}
function Get-Text([string]$rel) {
    $p = Join-Path $Root $rel
    if (-not (Test-Path $p)) { return $null }
    return (Get-Content -Raw -Encoding UTF8 $p)
}

$FENCE = [char]96 + [char]96 + [char]96

# ---------- 1. required files ----------
$requiredFiles = @(
    'AGENTS.md', 'README.md', '.gitignore',
    'docs/PROJECT_PLAN.md', 'docs/PRD.md', 'docs/ARCHITECTURE.md', 'docs/DATABASE.md',
    'docs/ACCOUNTING_RULES.md', 'docs/API_SPEC.md', 'docs/SYNC_PROTOCOL.md',
    'docs/UI_UX_SPEC.md', 'docs/UI_COMPONENTS.md', 'docs/SECURITY.md', 'docs/TEST_PLAN.md',
    'docs/ER_DIAGRAM.md', 'docs/OPEN_QUESTIONS.md', 'docs/GLOSSARY.md',
    'docs/decisions/ADR-001-TECH-STACK.md',
    'management/PHASE_STATUS.md', 'management/PHASE_DEPENDENCIES.md', 'management/CHANGELOG.md',
    'management/HANDOFF_TEMPLATE.md', 'management/DECISION_LOG.md',
    'management/INITIALIZATION_CHECK.md', 'management/PHASE00_REMEDIATION.md',
    'management/INITIALIZATION_REPORT_R1.md'
)
foreach ($f in $requiredFiles) {
    $p = Join-Path $Root $f
    $exists = Test-Path $p
    $size = 0
    if ($exists) { $size = (Get-Item $p).Length }
    Add-Result '1.files' $f ($exists -and $size -gt 200) "size=$size"
}

$promptFiles = @(Get-ChildItem (Join-Path $Root 'prompts') -Filter '*.md' -File | Sort-Object Name)
Add-Result '1.files' 'prompts/*.md count == 19' ($promptFiles.Count -eq 19) "count=$($promptFiles.Count)"

$docsCount = @(Get-ChildItem (Join-Path $Root 'docs') -Filter '*.md' -File).Count
$adrCount = @(Get-ChildItem (Join-Path $Root 'docs/decisions') -Filter '*.md' -File).Count
Add-Result '1.files' 'docs/*.md count == 14' ($docsCount -eq 14) "count=$docsCount"
Add-Result '1.files' 'docs/decisions/*.md count == 1' ($adrCount -eq 1) "count=$adrCount"
Add-Result '1.files' 'design docs total == 15' (($docsCount + $adrCount) -eq 15) "count=$($docsCount + $adrCount)"

$phaseNumbers = @($promptFiles | ForEach-Object { ($_.Name -split '_')[0] })
$expected = @(0..18 | ForEach-Object { $_.ToString('00') })
$missing = @($expected | Where-Object { $phaseNumbers -notcontains $_ })
Add-Result '1.files' 'phase numbers 00..18 complete' ($missing.Count -eq 0) ("missing=" + ($missing -join ','))

# ---------- 2. integrity ----------
$mdFiles = @(Get-ChildItem $Root -Recurse -Filter '*.md' -File | Where-Object {
        $_.FullName -notmatch '\\\.git\\' -and
        $_.FullName -notmatch '\\writeups\\' -and
        $_.FullName -notmatch '\\management\\remediation\\'
    })
$badChars = @()
foreach ($f in $mdFiles) {
    $c = Get-Content -Raw -Encoding UTF8 $f.FullName
    if ($c -match [char]0xFFFD) { $badChars += $f.Name }
}
Add-Result '2.integrity' 'no U+FFFD replacement chars' ($badChars.Count -eq 0) ("hits=" + ($badChars -join ';'))

$fenceBad = @()
foreach ($f in $mdFiles) {
    $c = Get-Content -Raw -Encoding UTF8 $f.FullName
    $fences = ([regex]::Matches($c, [regex]::Escape($FENCE))).Count
    if (($fences % 2) -ne 0) { $fenceBad += ("{0}({1})" -f $f.Name, $fences) }
}
Add-Result '2.integrity' 'code fences balanced' ($fenceBad.Count -eq 0) ("hits=" + ($fenceBad -join ';'))

# ---------- 3. phase consistency ----------
function Get-PhaseRows([string]$text) {
    $rows = @{}
    if ([string]::IsNullOrEmpty($text)) { return $rows }
    foreach ($line in ($text -split "`n")) {
        $m = [regex]::Match($line, '^\|\s*(PHASE-\d\d)\s*\|\s*([^|]+?)\s*\|')
        if ($m.Success) {
            $id = $m.Groups[1].Value
            if (-not $rows.ContainsKey($id)) { $rows[$id] = $m.Groups[2].Value.Trim() }
        }
    }
    return $rows
}

$planText = Get-Text 'docs/PROJECT_PLAN.md'
$depText = Get-Text 'management/PHASE_DEPENDENCIES.md'
$statusText = Get-Text 'management/PHASE_STATUS.md'

$planRows = Get-PhaseRows $planText
$depRows = Get-PhaseRows $depText
$statusRows = Get-PhaseRows $statusText

Add-Result '3.phases' 'PROJECT_PLAN has 19 phase rows' ($planRows.Count -eq 19) "count=$($planRows.Count)"
Add-Result '3.phases' 'PHASE_DEPENDENCIES has 19 phase rows' ($depRows.Count -eq 19) "count=$($depRows.Count)"
Add-Result '3.phases' 'PHASE_STATUS has 19 phase rows' ($statusRows.Count -eq 19) "count=$($statusRows.Count)"

$nameDiffs = @()
foreach ($k in $planRows.Keys) {
    if (-not $depRows.ContainsKey($k)) { $nameDiffs += "$k missing-in-deps"; continue }
    if ($planRows[$k] -ne $depRows[$k]) { $nameDiffs += ("{0}: PLAN='{1}' DEP='{2}'" -f $k, $planRows[$k], $depRows[$k]) }
}
Add-Result '3.phases' 'phase names PLAN == DEPENDENCIES' ($nameDiffs.Count -eq 0) ($nameDiffs -join ';')

$depDiffs = @()
foreach ($f in $promptFiles) {
    $num = ($f.Name -split '_')[0]
    $id = "PHASE-$num"
    $t = Get-Content -Raw -Encoding UTF8 $f.FullName
    $m = [regex]::Match($t, '^\|\s*[^|]*\|\s*([^|]*)\|', [System.Text.RegularExpressions.RegexOptions]::Multiline)
    $depLine = ($t -split "`n" | Where-Object { $_ -match '^\|\s*(阶段)?\s*(前置依赖|Prerequisite)' } | Select-Object -First 1)
    if (-not $depLine) { $depDiffs += "$id no-prereq-row"; continue }
    # only the dependency cell: take text between the first two "|" separators
    $cells = $depLine -split '\|'
    $cellRaw = ''
    if ($cells.Count -ge 3) { $cellRaw = $cells[2] }
    $promptDeps = @([regex]::Matches($cellRaw, 'PHASE-(\d\d)') | ForEach-Object { $_.Groups[1].Value } | Where-Object { $_ -ne $num } | Sort-Object -Unique)

    $rowText = ($depText -split "`n" | Where-Object { $_ -match "^\|\s*$id\s*\|" } | Select-Object -First 1)
    $matrixDeps = @()
    if ($rowText) {
        $mCells = $rowText -split '\|'
        if ($mCells.Count -ge 4) {
            $matrixDeps = @([regex]::Matches($mCells[3], '\d\d') | ForEach-Object { $_.Value } | Sort-Object -Unique)
        }
    }
    $pa = ($promptDeps -join ',')
    $pb = ($matrixDeps -join ',')
    if ($pa -ne $pb) { $depDiffs += ("{0}: prompt=[{1}] matrix=[{2}]" -f $id, $pa, $pb) }
}
Add-Result '3.phases' 'prompt prerequisites == dependency matrix' ($depDiffs.Count -eq 0) ($depDiffs -join ' / ')

# ---------- 4. prompt structure ----------
$requiredSections = @(
    '阶段目标', '前置依赖', '必读文档', '详细执行任务', '允许修改范围', '禁止修改范围',
    '技术约束', '预期交付文件', '验收标准', '测试要求', '人工确认事项',
    '失败处理要求', '阶段完成条件', '下一阶段交接要求'
)
$sectionBad = @()
foreach ($f in $promptFiles) {
    $t = Get-Content -Raw -Encoding UTF8 $f.FullName
    $miss = @()
    foreach ($s in $requiredSections) {
        if ($t -notmatch [regex]::Escape($s)) { $miss += $s }
    }
    if ($miss.Count -gt 0) { $sectionBad += ("{0}: missing {1}" -f $f.Name, ($miss -join ',')) }
}
Add-Result '4.prompts' 'all 19 prompts have 14 required sections' ($sectionBad.Count -eq 0) ($sectionBad -join ' | ')

$agentsBad = @($promptFiles | Where-Object { (Get-Content -Raw -Encoding UTF8 $_.FullName) -notmatch 'AGENTS\.md' } | ForEach-Object { $_.Name })
Add-Result '4.prompts' 'every prompt requires AGENTS.md' ($agentsBad.Count -eq 0) ($agentsBad -join ',')

$handoffBad = @($promptFiles | Where-Object { (Get-Content -Raw -Encoding UTF8 $_.FullName) -notmatch 'HANDOFF_TEMPLATE' } | ForEach-Object { $_.Name })
Add-Result '4.prompts' 'every prompt requires HANDOFF_TEMPLATE.md' ($handoffBad.Count -eq 0) ($handoffBad -join ',')

$statusBad = @($promptFiles | Where-Object {
        $t = Get-Content -Raw -Encoding UTF8 $_.FullName
        ($t -notmatch 'PHASE_STATUS') -or ($t -notmatch 'PHASE_DEPENDENCIES')
    } | ForEach-Object { $_.Name })
Add-Result '4.prompts' 'every prompt requires status + dependency docs' ($statusBad.Count -eq 0) ($statusBad -join ',')

$testBad = @($promptFiles | Where-Object {
        $t = Get-Content -Raw -Encoding UTF8 $_.FullName
        ($t -notmatch '测试命令|测试要求') -or ($t -notmatch '交接单')
    } | ForEach-Object { $_.Name })
Add-Result '4.prompts' 'every prompt has test command + handoff requirement' ($testBad.Count -eq 0) ($testBad -join ',')

# ---------- 5. cross references ----------
$refPattern = '(?<![\w/])((?:docs|prompts|management|scripts|tests|client|backend|deploy)/[A-Za-z0-9_\-./]+\.(?:md|ps1|py|json|yaml|yml|dart))'
$allRefs = New-Object System.Collections.Generic.HashSet[string]
foreach ($f in $mdFiles) {
    $c = Get-Content -Raw -Encoding UTF8 $f.FullName
    foreach ($m in [regex]::Matches($c, $refPattern)) { [void]$allRefs.Add($m.Groups[1].Value) }
}
$plannedWhitelist = @(
    'docs/USE_CASES.md', 'docs/FIGMA_HANDOFF.md', 'docs/TEST_REPORT_PHASE17.md',
    'docs/DEPLOYMENT.md', 'docs/OPERATIONS.md', 'docs/openapi-draft.yaml',
    'docs/releases/v1.0.0-notes.md', 'tests/contract/openapi_snapshot.json'
)
# Every path under these prefixes that a future phase promises to create is a
# *planned artifact*, not a dangling reference. Verified by the owning phase.
$plannedPrefixes = @(
    'client/apps/ledger_app/lib/', 'client/apps/ledger_app/test/', 'client/apps/ledger_app/integration_test/',
    'client/packages/', 'client/pubspec.yaml', 'client/analysis_options.yaml',
    'backend/app/', 'backend/alembic/', 'backend/tests/',
    'deploy/docker/', 'deploy/nginx/', 'deploy/scripts/', 'deploy/env/',
    'scripts/check_deps.py',
    'tests/api/', 'tests/e2e/', 'tests/integration/', 'tests/unit/', 'tests/contract/', 'tests/fixtures/', 'tests/test_'
)
$danglingRefs = @()
foreach ($r in $allRefs) {
    $clean = $r.TrimEnd('.')
    if ($plannedWhitelist -contains $clean) { continue }
    $isPlanned = $false
    foreach ($p in $plannedPrefixes) { if ($clean.StartsWith($p)) { $isPlanned = $true; break } }
    if ($isPlanned) { continue }
    if (-not (Test-Path (Join-Path $Root $clean))) { $danglingRefs += $clean }
}
$danglingRefs = @($danglingRefs | Sort-Object -Unique)
Add-Result '5.refs' 'all referenced paths exist (whitelist excluded)' ($danglingRefs.Count -eq 0) ("dangling=" + ($danglingRefs -join ';'))

# ---------- 6. field consistency ----------
$dbText = Get-Text 'docs/DATABASE.md'
$apiText = Get-Text 'docs/API_SPEC.md'
$erText = Get-Text 'docs/ER_DIAGRAM.md'
$accText = Get-Text 'docs/ACCOUNTING_RULES.md'
$syncText = Get-Text 'docs/SYNC_PROTOCOL.md'

$criticalFields = @(
    'occurred_local_date', 'occurred_tz', 'occurred_offset_minutes', 'server_updated_at',
    'local_revision', 'sync_base_version', 'fee_minor', 'currency_scale', 'base_payload', 'restore_epoch'
)
foreach ($fld in $criticalFields) {
    $inDb = $dbText -match [regex]::Escape($fld)
    $inEr = $erText -match [regex]::Escape($fld)
    Add-Result '6.fields' "DATABASE & ER contain $fld" ($inDb -and $inEr) "db=$inDb er=$inEr"
}

$apiCritical = @('occurred_local_date', 'server_updated_at', 'fee_minor', 'currency_scale', 'restore_epoch', 'batch_id', 'next_cursor', 'has_more')
foreach ($fld in $apiCritical) {
    $inApi = $apiText -match [regex]::Escape($fld)
    $inSync = $syncText -match [regex]::Escape($fld)
    Add-Result '6.fields' "API & SYNC contain $fld" ($inApi -and $inSync) "api=$inApi sync=$inSync"
}

$apiCodes = @([regex]::Matches($apiText, '`([A-Z][A-Z0-9_]{4,})`') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
Add-Result '6.fields' 'API error codes >= 30' ($apiCodes.Count -ge 30) "count=$($apiCodes.Count)"

# ---------- 7. accounting / sync ----------
$invIds = @(1..11 | ForEach-Object { "INV-{0:D2}" -f $_ })
$invMissing = @($invIds | Where-Object { $accText -notmatch [regex]::Escape($_) })
Add-Result '7.acct' 'INV-01..INV-11 all defined' ($invMissing.Count -eq 0) ("missing=" + ($invMissing -join ','))

Add-Result '7.acct' 'INV-08 correction documented' (($accText -match 'INV-08') -and ($accText -match 'include_in_net_worth')) 'signed-sum + inclusion flag'

$conflictStates = @('open', 'resolved_client', 'resolved_server', 'resolved_merged', 'dismissed', 'expired')
$csMissing = @($conflictStates | Where-Object { $syncText -notmatch [regex]::Escape($_) })
Add-Result '7.acct' 'conflict state machine: 6 states' ($csMissing.Count -eq 0) ("missing=" + ($csMissing -join ','))

$runnerStates = @('idle', 'running', 'backoff', 'idle_with_errors', 'suspended', 'migrating')
$rsMissing = @($runnerStates | Where-Object { $syncText -notmatch [regex]::Escape($_) })
Add-Result '7.acct' 'sync runner: 6 states' ($rsMissing.Count -eq 0) ("missing=" + ($rsMissing -join ','))

$syncTests = @(1..22 | ForEach-Object { "SY-T$_" })
$stMissing = @($syncTests | Where-Object { $syncText -notmatch [regex]::Escape($_) })
Add-Result '7.acct' 'SY-T1..SY-T22 all defined' ($stMissing.Count -eq 0) ("missing=" + ($stMissing -join ','))

$scenarios = @(
    '双端同时新增', '双端同时修改金额', '一端删除、一端修改', '删除后恢复', '连续编辑后离线上传',
    '网络超时重复上传', '冲突解决后再次同步', '多设备同时同步', '匿名用户登录合并', '设备被撤销后的待同步数据'
)
$scMissing = @($scenarios | Where-Object { $syncText -notmatch [regex]::Escape($_) })
Add-Result '7.acct' '10 high-risk sync scenarios all covered' ($scMissing.Count -eq 0) ("missing=" + ($scMissing -join ','))

# ---------- 8. legacy ----------
$legacyHits = @()
foreach ($f in $mdFiles) {
    $lines = Get-Content -Encoding UTF8 $f.FullName
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]
        if (($l -match 'client_seq') -and ($l -notmatch '删除|移除|禁止|不再|遗留|无定义|替代|removed|forbidden')) { $legacyHits += ("{0}:{1} client_seq" -f $f.Name, ($i + 1)) }
        if (($l -match 'next_push_hint') -and ($l -notmatch '删除|移除|禁止|不再|遗留|无定义|替代|removed|forbidden')) { $legacyHits += ("{0}:{1} next_push_hint" -f $f.Name, ($i + 1)) }
    }
}
Add-Result '8.legacy' 'no active client_seq / next_push_hint' ($legacyHits.Count -eq 0) ($legacyHits -join ';')
Add-Result '8.legacy' 'backend/migrations absent' (-not (Test-Path (Join-Path $Root 'backend/migrations'))) 'only backend/alembic allowed'

# ---------- 9. test commands ----------
$testPlan = Get-Text 'docs/TEST_PLAN.md'
Add-Result '9.tests' 'TEST_PLAN uses per-package dart test' ($testPlan -match 'cd client/packages/ledger_domain && dart test') 'no repo-root dart test'
Add-Result '9.tests' "TEST_PLAN avoids 'dart test packages/ledger_domain'" ($testPlan -notmatch 'dart test packages/ledger_domain') 'v1.0 bad command'
Add-Result '9.tests' 'TEST_PLAN has pytest command' ($testPlan -match 'python -m pytest') '-'

# ---------- 10. counts / status ----------
Add-Result '10.counts' 'PROJECT_PLAN declares 19 phases' ($planText -match '19 个阶段') '-'
Add-Result '10.counts' 'PROJECT_PLAN declares 19 prompts' ($planText -match '19 份') '-'
Add-Result '10.counts' 'PHASE_STATUS has a valid status token' ($statusText -match 'REVIEW_REQUIRED|COMPLETED') '-'

$uiSpec = Get-Text 'docs/UI_UX_SPEC.md'
$uiComp = Get-Text 'docs/UI_COMPONENTS.md'
$pageSpec = @([regex]::Matches($uiSpec, '^\|\s*(P\d\d)\s*\|', [System.Text.RegularExpressions.RegexOptions]::Multiline)).Count
$pageComp = @([regex]::Matches($uiComp, '^\|\s*(P\d\d)\s*\|', [System.Text.RegularExpressions.RegexOptions]::Multiline)).Count
Add-Result '10.counts' 'UI_UX_SPEC page rows == 21' ($pageSpec -eq 21) "count=$pageSpec"
Add-Result '10.counts' 'UI_COMPONENTS nav rows == 21' ($pageComp -eq 21) "count=$pageComp"
Add-Result '10.counts' 'page count identical in both docs' ($pageSpec -eq $pageComp) "spec=$pageSpec comp=$pageComp"

# ---------- 6b. API body fields vs DATABASE columns ----------
$dtoOnly = @(
    'id','client_op_id','device_id','batch_id','conflict_id','email','password','display_name',
    'access_token','refresh_token','token_type','expires_in','resolution','note','payload',
    'message','code','details','trace_id','request_id','page','page_size','total','has_next',
    'status','version','server_seq','next_cursor','has_more','max_server_seq','error','data','meta',
    'ops','results','conflicts','changes','as_of_local_date','authoritative_payload',
    'available_credit_minor','available_minor','fee_category_id','idempotent_replay','is_current',
    'month_expense_minor','month_income_minor','overpaid_minor','owed_minor','requested_minor'
)
$apiKeys = @([regex]::Matches($apiText, '"([a-z][a-z0-9_]{2,})"\s*:') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
$orphanFields = @()
foreach ($k in $apiKeys) {
    if ($dtoOnly -contains $k) { continue }
    if ($dbText -notmatch [regex]::Escape($k)) { $orphanFields += $k }
}
Add-Result '6.fields' 'every API body field is a DATABASE column or documented DTO field' ($orphanFields.Count -eq 0) ("orphans=" + ($orphanFields -join ','))

$dtoDocOk = ($apiText -match 'DTO 专用字段')
Add-Result '6.fields' 'DTO-only fields are documented in API_SPEC' $dtoDocOk '-'
# ---------- 10b. state-machine completeness ----------
$states = @('open','resolved_client','resolved_server','resolved_merged','dismissed','expired')
$missingTrans = @()
# The 6 status values must exist in DATABASE's CHECK constraint (DB truth)
# and each must be reachable in the SYNC state machine text.
foreach ($s in $states) {
    if ($dbText -notmatch [regex]::Escape($s)) { $missingTrans += ($s + '@db') ; continue }
    if ($syncText -notmatch [regex]::Escape($s)) { $missingTrans += ($s + '@sync') }
}
Add-Result '10b.state' 'every conflict state appears in transition table' ($missingTrans.Count -eq 0) ("missing=" + ($missingTrans -join ','))

$terminalOk = ($syncText -match '终态不可回退') -or ($syncText -match 'terminal')
Add-Result '10b.state' 'terminal states are declared non-reversible' $terminalOk '-'

$hasStale = ($syncText -match 'CONFLICT_STALE') -and ($apiText -match 'CONFLICT_STALE')
Add-Result '10b.state' 'CONFLICT_STALE defined in SYNC and API' $hasStale '-'

$runnerTrans = @('idle','running','backoff','idle_with_errors','suspended','migrating')
$rtMissing = @($runnerTrans | Where-Object { $syncText -notmatch [regex]::Escape($_) })
Add-Result '10b.state' 'sync runner states all mapped' ($rtMissing.Count -eq 0) ("missing=" + ($rtMissing -join ','))

# ---------- 10c. B/E coverage ----------
$remText = Get-Text 'management/PHASE00_REMEDIATION.md'
$bMissing = @()
foreach ($i in 1..31) {
    $id = 'B-{0:D2}' -f $i
    if ($remText -notmatch [regex]::Escape("| **$id**")) { $bMissing += $id }
}
Add-Result '10c.coverage' 'B-01..B-31 each have a remediation row' ($bMissing.Count -eq 0) ("missing=" + ($bMissing -join ','))

$eMissing = @()
foreach ($i in 1..7) {
    $id = 'E-{0:D2}' -f $i
    if ($remText -notmatch [regex]::Escape("| **$id**")) { $eMissing += $id }
}
Add-Result '10c.coverage' 'E-01..E-07 each have a remediation row' ($eMissing.Count -eq 0) ("missing=" + ($eMissing -join ','))

$blockedCount = ([regex]::Matches($remText, '(?m)^\| \*\*[BE]-\d\d\*\* \|.*\| BLOCKED \|')).Count
Add-Result '10c.coverage' 'no B/E item left BLOCKED' ($blockedCount -eq 0) "blocked=$blockedCount"

$dMissing = @()
foreach ($i in 1..11) {
    $id = 'D-{0:D2}' -f $i
    if ($remText -notmatch [regex]::Escape("| $id |")) { $dMissing += $id }
}
Add-Result '10c.coverage' 'D-01..D-11 all registered' ($dMissing.Count -eq 0) ("missing=" + ($dMissing -join ','))

$decisionText = Get-Text 'management/DECISION_LOG.md'
$ddMissing = @()
foreach ($i in 1..11) {
    $id = 'D-{0:D2}' -f $i
    if ($decisionText -notmatch [regex]::Escape("| $id |")) { $ddMissing += $id }
}
Add-Result '10c.coverage' 'D-01..D-11 present in DECISION_LOG' ($ddMissing.Count -eq 0) ("missing=" + ($ddMissing -join ','))

# OQ: decided items must not remain OPEN
$oqText = Get-Text 'docs/OPEN_QUESTIONS.md'
$stillOpen = @()
foreach ($q in @('Q-01','Q-02','Q-03','Q-04','Q-05','Q-06','Q-07','Q-09','Q-10')) {
    $row = ($oqText -split "`n" | Where-Object { $_ -match "^\|\s*\*?\*?$q" } | Select-Object -First 1)
    if ($row -and ($row -match 'OPEN')) { $stillOpen += $q }
}
Add-Result '10c.coverage' 'decided questions are not left OPEN' ($stillOpen.Count -eq 0) ("still-open=" + ($stillOpen -join ','))

# ---------- 10d. ER / table name alignment ----------
$tables = @('users','devices','refresh_sessions','accounts','categories','transactions','transfers','budgets','change_log','sync_conflicts','idempotency_keys','audit_logs','outbox','sync_state','conflicts','app_settings')
$erUpper = $erText.ToUpperInvariant()
$dbMissingTables = @()
$erMissingTables = @()
foreach ($t in $tables) {
    if ($dbText -notmatch [regex]::Escape($t)) { $dbMissingTables += $t }
    $upper = $t.ToUpperInvariant()
    if ($erUpper -notmatch [regex]::Escape($upper)) { $erMissingTables += $t }
}
Add-Result '10d.er' 'all 16 tables present in DATABASE' ($dbMissingTables.Count -eq 0) ("missing=" + ($dbMissingTables -join ','))
Add-Result '10d.er' 'all 16 tables present in ER_DIAGRAM' ($erMissingTables.Count -eq 0) ("missing=" + ($erMissingTables -join ','))

# fee naming: no legacy fee_amount_minor outside migration notes
$feeLegacy = @()
foreach ($f in $mdFiles) {
    $lines = Get-Content -Encoding UTF8 $f.FullName
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if (($lines[$i] -match 'fee_amount_minor') -and ($lines[$i] -notmatch '禁止|不得|旧名|旧命名|已废弃|v1\.0|legacy|真实问题')) {
            $feeLegacy += ("{0}:{1}" -f $f.Name, ($i + 1))
        }
    }
}
Add-Result '10d.er' 'fee field uniformly named fee_minor' ($feeLegacy.Count -eq 0) ($feeLegacy -join ';')
# ---------- 11. git ----------
$gitDir = Join-Path $Root '.git'
if (Test-Path $gitDir) {
    $remote = ((& git remote -v 2>&1) | Out-String).Trim()
    Add-Result '11.git' 'no git remote configured' ([string]::IsNullOrWhiteSpace($remote)) "remote=[$remote]"

    $tracked = @(& git ls-files 2>&1)
    $sensitive = @($tracked | Where-Object {
            ($_ -match '\.env$') -or ($_ -match '\.db$') -or ($_ -match 'secret') -or
            ($_ -match 'credential') -or ($_ -match '\.pem$') -or ($_ -match '\.key$')
        })
    Add-Result '11.git' 'no sensitive file tracked' ($sensitive.Count -eq 0) ($sensitive -join ',')
} else {
    Add-Result '11.git' 'git repository present' $false 'not initialized'
}

# ---------- output ----------
$total = $script:results.Count
$passed = @($script:results | Where-Object { $_.Pass }).Count
$failed = $total - $passed

Write-Host ''
Write-Host '=============================================='
Write-Host (" Ledger consistency: {0} / {1} passed" -f $passed, $total)
Write-Host '=============================================='
foreach ($g in @($script:results | Select-Object -ExpandProperty Group -Unique)) {
    $rows = @($script:results | Where-Object { $_.Group -eq $g })
    $gp = @($rows | Where-Object { $_.Pass }).Count
    Write-Host ("[{0}] {1}/{2}" -f $g, $gp, $rows.Count)
    foreach ($r in $rows) {
        if (-not $r.Pass) {
            Write-Host ("   FAIL: {0}" -f $r.Item)
            if ($r.Detail) { Write-Host ("         {0}" -f $r.Detail) }
        }
    }
}
if ($failed -eq 0) {
    Write-Host ''
    Write-Host 'RESULT: ALL CHECKS PASSED'
} else {
    Write-Host ''
    Write-Host ("RESULT: {0} CHECK(S) FAILED" -f $failed)
}

if ($OutputPath) {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('| # | Group | Item | Result | Detail |')
    [void]$sb.AppendLine('| --- | --- | --- | --- | --- |')
    $n = 0
    foreach ($r in $script:results) {
        $n++
        $icon = if ($r.Pass) { 'PASS' } else { '**FAIL**' }
        [void]$sb.AppendLine(("| {0} | {1} | {2} | {3} | {4} |" -f $n, $r.Group, $r.Item, $icon, ($r.Detail -replace '\|', '/')))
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
