# DSF concurrency v0.1.9 - TEST only; run exclusively, no other database activity.
[CmdletBinding()]
param(
    [ValidateSet('All', 'SqlServer', 'PostgreSql')][string]$Provider='All',
    [ValidateSet('All', 'Baseline', 'Security', 'AdministrativeSlots', 'Modules')][string]$Suite='All'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
Import-Module (Join-Path $root 'scripts/common/DsfEnvironmentGuard.psm1') -Force
$m = Get-Content (Join-Path $root 'database/manifest.json') -Raw | ConvertFrom-Json
if ($m.database_revision -cne 'MI00025' -or @($m.scripts).Count -ne 25) {
    throw 'Unexpected revision'
}
foreach ($s in $m.scripts) {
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
$providers = @(switch ($Provider) {
    'SqlServer' {
        'sqlserver'
    } 'PostgreSql' {
        'postgresql'
    } 'All' {
        'sqlserver';
        'postgresql'
    }
})
$selectedIds = @(switch ($Suite) {
    'All' {
        'TS47';
        'TS48';
        'TS87';
        'TS88';
        'TS99';
        'TS104'
    } 'Modules' {
        'TS104'
    } 'Baseline' {
        'TS47';
        'TS48'
    } 'Security' {
        'TS87';
        'TS88';
        'TS99'
    } 'AdministrativeSlots' {
        'TS99'
    }
})
$report = [ordered]@{
    revision = 'MI00025';
    version = '0.1.9';
    suite = $Suite;
    status = 'incomplete';
    results = @();
    history = @()
}
$reportDir = Join-Path $root '_local/reports/structure';
New-Item -ItemType Directory -Force $reportDir | Out-Null
$run = Join-Path $root ('_local/temp/concurrency-' + [guid]::NewGuid().ToString('N'));
New-Item -ItemType Directory -Force $run | Out-Null
function Start-Probe($file, $label) {
    $stdout = Join-Path $run ($label + '.out');
    $stderr = Join-Path $run ($label + '.err')
    $exe = if ($p -eq 'sqlserver') {
        'sqlcmd.exe'
    } else {
        'psql.exe'
    }
    if ($p -eq 'sqlserver') {
        $boundFile = Join-Path $run ($label + '-bound.sql')
        $null = New-DsfSqlcmdInput $boundFile $identityFile $file
    }
    $nativeArgs = if ($p -eq 'sqlserver') {
        @('-I', '-S', '.\SQLEXPRESS', '-d', 'dsf_business_test', '-U', $cred.UserName, '-C', '-b', '-l', '10', '-t', '45', '-y', '0', '-v', "DsfEnvironmentId=$binding", '-i', ('"' + $boundFile + '"'))
    } else {
        @('-X', '-w', '-h', 'localhost', '-p', '5432', '-d', 'dsf_business_test', '-U', $cred.UserName, '-qAt', '-v', 'ON_ERROR_STOP=1', '-v', "DsfEnvironmentId=$binding", '-f', ('"' + $identityFile + '"'), '-f', ('"' + $file + '"'))
    }
    $proc = Start-Process -FilePath (Get-Command $exe -ErrorAction Stop).Source -ArgumentList $nativeArgs -RedirectStandardOutput $stdout -RedirectStandardError $stderr -NoNewWindow -PassThru
    # Retain the native process handle before the child exits (Windows PowerShell 5.1).
    $null = $proc.Handle
    [pscustomobject]@{
        proc = $proc;
        stdout = $stdout;
        stderr = $stderr
    }
}
function Read-Probe($x) {
    ((Get-Content -LiteralPath $x.stdout -Raw -ErrorAction SilentlyContinue), (Get-Content -LiteralPath $x.stderr -Raw -ErrorAction SilentlyContinue)) -join "`n"
}
function Finish-Probe($x) {
    if (!$x.proc.WaitForExit(60000)) {
        $x.proc.Kill();
        $x.proc.WaitForExit();
        throw 'Probe timeout'
    }
    $x.proc.WaitForExit()
    $x.proc.Refresh()
    $code = $x.proc.ExitCode
    if ($null -eq $code) {
        throw "Native exit code unavailable. Output: $($x.stdout); Error: $($x.stderr)"
    }
    [pscustomobject]@{code = [int]$code;text = (Read-Probe $x)}
}
function Invoke-Probe($file, $label) {
    Finish-Probe (Start-Probe $file $label)
}
try {
    foreach ($p in $providers) {
        $gp = if ($p -eq 'sqlserver') {
            'SqlServer'
        } else {
            'PostgreSql'
        };
        $server = if ($p -eq 'sqlserver') {
            '.\SQLEXPRESS'
        } else {
            'localhost'
        };
        $port = if ($p -eq 'sqlserver') {
            0
        } else {
            5432
        }
        Assert-DsfExecutionTarget -Provider $gp -Environment Test -Server $server -Database dsf_business_test -Operation IntegrationTest -Port $port
        $binding = Get-DsfTestBinding $p
        $identityFile = Join-Path $PSScriptRoot "structure/$p-Identity.sql"
        $cred = Import-Clixml (Join-Path $env:LOCALAPPDATA "DSF/Business/secrets/$p/test-migrator.xml");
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
            $history = Join-Path $PSScriptRoot "semantics/$p/History.sql";
            $before = Invoke-Probe $history "$p-before";
            if ($before.code -ne 0) {
                throw "History snapshot failed ($p, exit $($before.code)). Output: $($before.text)"
            }
            try {
                foreach ($id in $selectedIds) {
                    $token = 'DSF_' + [guid]::NewGuid().ToString('N');
                    $files = @{};
                    $a = $null;
                    $b = $null;
                    $clean = $false;
                    $passed = $false;
                    $detail = '';
                    $overlap = $false;
                    $attempted = $false;
                    $insertWaitObserved = $null;
                    $updateWaitObserved = $null
                    foreach ($phase in 'Setup', 'A', 'B', 'Count', 'Cleanup', 'Ready') {
                        $src = Join-Path $PSScriptRoot "concurrency/$p/$id-$phase.sql";
                        $dest = Join-Path $run "$p-$id-$phase.sql";
                        [IO.File]::WriteAllText($dest, ((Get-Content $src -Raw).Replace('__TOKEN__', $token)), [Text.UTF8Encoding]::new($false));
                        $files[$phase] = $dest
                    }
                    try {
                        $attempted = $true;
                        $setup = Invoke-Probe $files.Setup "$p-$id-setup";
                        if ($setup.code -ne 0) {
                            throw ('Setup failed: ' + $setup.text)
                        }
                        $a = Start-Probe $files.A "$p-$id-a";
                        $watch = [Diagnostics.Stopwatch]::StartNew();
                        $ready = $false;
                        $probeNo = 0
                        while (!$a.proc.HasExited -and $watch.Elapsed.TotalSeconds -lt 15) {
                            $probeNo++;
                            $r = Invoke-Probe $files.Ready "$p-$id-ready-$probeNo"
                            if ($r.code -ne 0) {
                                throw "Readiness probe failed: $($r.text)"
                            }
                            if ($r.text.Trim() -eq 'DSF_LOCK_HELD') {
                                $ready = $true;
                                break
                            }
                            if ($r.text.Trim() -ne 'DSF_LOCK_FREE') {
                                throw "Unexpected readiness response: $($r.text)"
                            }
                            Start-Sleep -Milliseconds 200
                        }
                        if (!$ready -or $a.proc.HasExited) {
                            throw 'A transaction lock not observed'
                        }
                        $b = Start-Probe $files.B "$p-$id-b";
                        Start-Sleep -Seconds 2
                        $r = Invoke-Probe $files.Ready "$p-$id-overlap"
                        $overlap = ($r.code -eq 0 -and $r.text.Trim() -eq 'DSF_LOCK_HELD' -and !$a.proc.HasExited -and !$b.proc.HasExited)
                        $ar = Finish-Probe $a;
                        $br = Finish-Probe $b;
                        $count = Invoke-Probe $files.Count "$p-$id-count"
                        if ($id -in 'TS87', 'TS88', 'TS99', 'TS104') {
                            $state = if ($p -eq 'sqlserver') {
                                '2601'
                            } else {
                                '23505'
                            }
                            $object = 'ux_usuario_posicao_admin'
                            if ($id -eq 'TS104') {
                                $state = if ($p -eq 'sqlserver') { '51191' } else { 'P0191' }
                                $object = 'ciclo_modulo_dependencia'
                            }
                            $lines = @($br.text.Trim() -split '\r?\n' | ForEach-Object {$_.Trim()} | Where-Object {$_})
                            if ($id -eq 'TS99') {
                                $updateWaitObserved = $lines.Count -eq 2 -and $lines[0] -ceq 'DSF_UPDATE_WAIT_OBSERVED'
                                $waitObserved = $updateWaitObserved
                            } else {
                                $insertWaitObserved = $lines.Count -eq 2 -and $lines[0] -ceq 'DSF_INSERT_WAIT_OBSERVED'
                                $waitObserved = $insertWaitObserved
                            }
                            $rejected = $br.code -eq 0 -and $lines.Count -eq 2 -and $lines[1] -ceq "DSF_EXPECTED_REJECTION|$state|$object"
                            $wantCount = switch ($id) {
                                'TS104' { '1' }
                                'TS87' {
                                    '1'
                                } 'TS88' {
                                    '4'
                                } 'TS99' {
                                    'DSF_REACTIVATION_COUNT|4|1'
                                }
                            }
                            $passed = $overlap -and $waitObserved -and $ar.code -eq 0 -and $ar.text.Trim() -ceq 'DSF_COMMITTED' -and $rejected -and $count.code -eq 0 -and $count.text.Trim() -ceq $wantCount
                        } else {
                            $want = if ($id -eq 'TS47') {
                                'ux_documento_estrategia_2'
                            } else {
                                'ux_pessoa_contato_principal'
                            }
                            $rejected = if ($p -eq 'sqlserver') {
                                $br.code -eq 0 -and $br.text.Trim() -ceq ('DSF_EXPECTED_REJECTION|2601|' + $want)
                            } else {
                                $br.code -eq 0 -and $br.text.Trim() -ceq ('DSF_EXPECTED_REJECTION|23505|' + $want)
                            }
                            $passed = $overlap -and $ar.code -eq 0 -and $ar.text -match 'DSF_COMMITTED' -and $rejected -and $count.code -eq 0 -and $count.text.Trim() -eq '1'
                        }
                        $detail = "A: $($ar.text)`nB: $($br.text)`nCount: $($count.text)"
                    } catch {
                        $detail = $_.Exception.Message
                    } finally {
                        foreach ($x in @($a, $b)) {
                            if ($null -ne $x -and !$x.proc.HasExited) {
                                $x.proc.Kill();
                                $x.proc.WaitForExit()
                            }
                        }
                        foreach ($x in @($a, $b)) {
                            if ($null -ne $x) {
                                $detail += "`nProcess output: $(Read-Probe $x)"
                            }
                        }
                        if ($attempted) {
                            try {
                                $c = Invoke-Probe $files.Cleanup "$p-$id-cleanup";
                                $clean = $c.code -eq 0 -and $c.text -match 'DSF_CLEAN' -and $c.text -notmatch 'DSF_RESIDUAL';
                                $detail += "`nCleanup: $($c.text)"
                            } catch {
                                $detail += "`nCleanup failed: $($_.Exception.Message)"
                            }
                        }
                        $status = if ($passed -and $clean) {
                            'passed'
                        } else {
                            'review-required'
                        };
                        $report.results += [pscustomobject]@{
                            provider = $p;
                            id = $id;
                            token = $token;
                            overlap = $overlap;
                            insertWaitObserved = $insertWaitObserved;
                            updateWaitObserved = $updateWaitObserved;
                            cleanup = $clean;
                            status = $status;
                            detail = $detail
                        };
                        Write-Host "$p $id $status"
                    }
                    if (!$clean) {
                        throw "Cleanup not confirmed: $token. See $run"
                    }
                }
            } finally {
                $after = Invoke-Probe $history "$p-after";
                $same = $after.code -eq 0 -and $before.text -ceq $after.text;
                $report.history += [pscustomobject]@{provider = $p;preserved = $same};
                if (!$same) {
                    throw 'History changed'
                }
            }
        } finally {
            Remove-Item Env:SQLCMDPASSWORD, Env:PGPASSWORD -ErrorAction SilentlyContinue;
            $cred = $null
        }
    }
    $report.status = if ($report.results.Count -eq $selectedIds.Count * $providers.Count -and @($report.results | Where-Object status -ne 'passed').Count -eq 0) {
        'passed'
    } else {
        'review-required'
    }
} catch {
    $report['error'] = $_.Exception.Message;
    throw
} finally {
    $report['workDirectory'] = $run;
    $path = Join-Path $reportDir ('concurrency-' + [guid]::NewGuid().ToString('N') + '.json');
    $report | ConvertTo-Json -Depth 10 | Set-Content -Encoding UTF8 $path;
    Write-Host $path
}
if ($report.status -ne 'passed') {
    exit 1
};
exit 0
