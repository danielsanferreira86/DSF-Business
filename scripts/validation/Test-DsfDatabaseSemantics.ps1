# DSF semantic tests v0.1.19 - TEST only
[CmdletBinding()]
param(
    [ValidateSet('SqlServer', 'PostgreSql', 'All')][string]$Provider='All',
    [ValidateSet('All', 'Complementary', 'Baseline', 'Correction', 'Geography', 'Organization', 'Security', 'TokenHash', 'AdministrativeSlots', 'LocalizedDiagnostics', 'Login', 'Parameters', 'Modules', 'Audit', 'AuditOrigin', 'ProfileCodes', 'ProfileLinks', 'GeographicCodes', 'CatalogCodes', 'CatalogScope', 'HistoryFormat', 'DocumentIdentity', 'Seeds', 'Performance')][string]$Suite='All'
)
$selectedProviders = @(switch ($Provider) {
    'SqlServer' {
        'sqlserver'
    } 'PostgreSql' {
        'postgresql'
    } 'All' {
        'sqlserver';
        'postgresql'
    }
})
# TS47/TS48, TS87/TS88 and TS99 belong to the concurrency runner.
$allIds = @(1 .. 46;49 .. 86;89 .. 98;100;101;102;103;105;106;107;108;109;110;111;112;113..122)
$ids = @(switch ($Suite) {
    'All' {
        $allIds
    } 'Complementary' {
        33 .. 46
    } 'Baseline' {
        1 .. 32
    } 'Correction' {
        39
    } 'Geography' {
        49 .. 60
    } 'Organization' {
        61 .. 72
    } 'Security' {
        73 .. 86;
        89 .. 98
    } 'LocalizedDiagnostics' {
        78, 86, 94
    } 'Seeds' {
        105
    } 'Audit' {
        103;108;109
    } 'AuditOrigin' {
        109
    } 'ProfileCodes' {
        110;111
    } 'GeographicCodes' {
        112
    } 'CatalogCodes' {
        113..117
    } 'CatalogScope' {
        122
    } 'HistoryFormat' {
        118
    } 'DocumentIdentity' {
        119..121
    } 'ProfileLinks' {
        111
    } 'Modules' {
        102;106
    } 'Performance' {
        107
    } 'Parameters' {
        101
    } 'Login' {
        100
    } 'TokenHash' {
        89 .. 93
    } 'AdministrativeSlots' {
        94 .. 98
    }
})
$expectedCount = $ids.Count * $selectedProviders.Count
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
Import-Module (Join-Path $root 'scripts/common/DsfEnvironmentGuard.psm1') -Force
$dir = Join-Path $PSScriptRoot 'semantics'
$expected = Get-Content (Join-Path $dir 'Expected.json') -Raw | ConvertFrom-Json
$manifest = Get-Content (Join-Path $root 'database/manifest.json') -Raw | ConvertFrom-Json
if ($manifest.database_revision -cne 'MI00025' -or @($manifest.scripts).Count -ne 25) {
    throw 'Unexpected revision'
}
foreach ($s in $manifest.scripts) {
    foreach ($p in 'sqlserver', 'postgresql') {
        $e = $s.providers.$p;
        if ($e.path -cne "$p/migrations/$($s.code).sql" -or (Get-FileHash (Join-Path $root ('database/' + $e.path))).Hash -ine $e.sha256) {
            throw 'Migration checksum mismatch'
        }
    }
}
foreach ($v in 'SQLCMDPASSWORD', 'PGPASSWORD', 'PGHOSTADDR', 'PGSERVICE', 'PGOPTIONS', 'PGPASSFILE', 'PGSSLMODE') {
    if (Test-Path "Env:$v") {
        throw "Inherited environment: $v"
    }
}
$reportDir = Join-Path $root '_local/reports/structure';
New-Item -ItemType Directory -Force $reportDir | Out-Null
$report = [ordered]@{
    revision = 'MI00025';
    executorVersion = '0.1.19';
    selectedProviders = $selectedProviders;
    expectedCount = $expectedCount;
    status = 'incomplete';
    results = @();
    history = @()
    securityFixtureCounts = @()
}
$boundFile = Join-Path $root ('_local/temp/semantic-' + [guid]::NewGuid().ToString('N') + '.sql')
function Invoke-Probe($file) {
    $old = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        if ($p -eq 'sqlserver') {
            $inputFile = New-DsfSqlcmdInput $boundFile $identityFile $file (Join-Path $root 'database/sqlserver/seeds')
            $lines = & sqlcmd -I -S '.\SQLEXPRESS' -d dsf_business_test -U $cred.UserName -C -b -y 0 -v "DsfEnvironmentId=$binding" -i $inputFile 2>&1
        }
        else {
            $lines = & psql -X -w -h localhost -p 5432 -d dsf_business_test -U $cred.UserName -qAt -v ON_ERROR_STOP=1 -v "DsfEnvironmentId=$binding" -f $identityFile -f $file 2>&1
        }
        $exit = $LASTEXITCODE
        return [pscustomobject]@{code = $exit;text = ($lines | ForEach-Object { $_.ToString() }) -join "`n"}
    } finally {
        $ErrorActionPreference = $old
    }
}
try {
    foreach ($p in $selectedProviders) {
        $guardProvider = if ($p -eq 'sqlserver') {
            'SqlServer'
        } else {
            'PostgreSql'
        }
        $server = if ($p -eq 'sqlserver') {
            '.\SQLEXPRESS'
        } else {
            'localhost'
        }
        $port = if ($p -eq 'sqlserver') {
            0
        } else {
            5432
        }
        Assert-DsfExecutionTarget -Provider $guardProvider -Environment Test -Server $server -Database dsf_business_test -Operation IntegrationTest -Port $port
        $binding = Get-DsfTestBinding $p
        $identityFile = Join-Path $PSScriptRoot "structure/$p-Identity.sql"
        $cred = Import-Clixml (Join-Path $env:LOCALAPPDATA "DSF/Business/secrets/$p/test-migrator.xml")
        if ($cred -isnot [PSCredential]) {
            throw 'Invalid credential'
        }
        Assert-DsfCredentialIdentity -Environment Test -Role Migrator -UserName $cred.UserName
        try {
            if ($p -eq 'sqlserver') {
                $env:SQLCMDPASSWORD = $cred.GetNetworkCredential().Password
            } else {
                $env:PGPASSWORD = $cred.GetNetworkCredential().Password
            }
            $countsFile = Join-Path $dir "$p/SecurityFixtureCounts.sql"
            $checkCounts = $Suite -in 'Security', 'All', 'Login', 'LocalizedDiagnostics', 'TokenHash', 'AdministrativeSlots'
            if ($checkCounts) {
                $initialCounts = Invoke-Probe $countsFile
                if ($initialCounts.code -ne 0 -or [string]::IsNullOrWhiteSpace($initialCounts.text)) {
                    throw 'Security fixture count snapshot failed'
                }
            }
            $before = Invoke-Probe (Join-Path $dir "$p/History.sql");
            if ($before.code -ne 0) {
                throw "History snapshot failed ($p): $($before.text)"
            }
            try {
                foreach ($i in $ids) {
                    $id = 'TS{0:D2}' -f $i;
                    $want = $expected.$p[[array]::IndexOf($allIds, $i)];
                    $r = Invoke-Probe (Join-Path $dir "$p/$id.sql")
                    $marker = [regex]::Match($r.text, "DSF_RESULT\|$id\|([^\r\n]+)")
                    $actual = $marker.Groups[1].Value.Trim();
                    $rollback = $r.text.Contains("DSF_ROLLBACK|$id")
                    $status = if ($r.code -ne 0 -or
                        !$marker.Success -or
                        !$rollback) {
                        'execution-error'
                    } elseif ($actual -ceq $want) {
                        'passed'
                    } else {
                        'divergent'
                    }
                    $report.results += [pscustomobject]@{
                        provider = $p;
                        id = $id;
                        expected = $want;
                        actual = $actual;
                        status = $status;
                        rollback = $rollback;
                        exitCode = $r.code;
                        output = $r.text
                    }
                    Write-Host "$p $id $status"
                }
            } finally {
                $after = Invoke-Probe (Join-Path $dir "$p/History.sql");
                $same = $after.code -eq 0 -and $before.text -ceq $after.text;
                $report.history += [pscustomobject]@{provider = $p;preserved = $same};
                if ($checkCounts) {
                    $finalCounts = Invoke-Probe $countsFile
                    $unchanged = $finalCounts.code -eq 0 -and $initialCounts.text -ceq $finalCounts.text
                    $report.securityFixtureCounts += [pscustomobject]@{
                        provider = $p
                        before = $initialCounts.text
                        after = $finalCounts.text
                        preserved = $unchanged
                    }
                    if (!$unchanged) {
                        throw 'Security fixture counts changed or snapshot failed'
                    }
                }
                if (!$same) {
                    throw 'History changed or snapshot failed'
                }
            }
        } finally {
            Remove-Item Env:SQLCMDPASSWORD, Env:PGPASSWORD -ErrorAction SilentlyContinue;
            $cred = $null
        }
    }
    $report.status = if ($report.results.Count -eq $expectedCount -and @($report.results | Where-Object status -ne 'passed').Count -eq 0) {
        'passed'
    } else {
        'review-required'
    }
} finally {
    $path = Join-Path $reportDir ('semantics-' + [guid]::NewGuid().ToString('N') + '.json');
    $report | ConvertTo-Json -Depth 10 | Set-Content -Encoding UTF8 $path;
    Write-Host $path
}
if ($report.status -ne 'passed') {
    exit 1
};
exit 0
