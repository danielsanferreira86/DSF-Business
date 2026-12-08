# ST.01.06.05.03 - v1.1.0 - complementary validation, TEST only
param([switch]$TestWrongPassword, [switch]$RepeatBaseline)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$db = Join-Path $root 'database'
$dll = Join-Path $root 'tools/DSF.DatabaseMigrator/bin/Debug/net10.0/DSF.DatabaseMigrator.dll'
$wrapper = Join-Path $root 'scripts/database/Invoke-DsfDatabaseMigrator.ps1'
$run = [guid]::NewGuid().ToString('N')
$temp = Join-Path $root "_local/temp/migrator-$run"
$report = Join-Path $root "_local/reports/migrator-test-$run.json"
$results = New-Object 'System.Collections.Generic.List[object]'
if (Test-Path Env:DSF_MIGRATOR_PASSWORD) {
    throw 'Inherited credential rejected.'
}
function Invoke-Native([string]$exe, [string[]]$arguments) {
    $old = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue';
        $out = & $exe @arguments 2>&1;
        $code = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $old
    }
    [pscustomobject]@{ Code = $code; Text = ($out | Out-String) }
}
function Check([string]$id, [bool]$ok) {
    $results.Add([pscustomobject]@{
        Provider = $provider;
        Test = $id;
        Passed = $ok
    })
    Write-Host "$provider $id : $ok"
    if (!$ok) {
        throw "Failed: $provider $id"
    }
}
function Run-Migrator([string]$mode, [string]$catalog, [string]$password) {
    try {
        if ($password) {
            $env:DSF_MIGRATOR_PASSWORD = $password
        };
        Invoke-Native 'dotnet' @($dll, $provider, $mode, $catalog)
    }
    finally {
        Remove-Item Env:DSF_MIGRATOR_PASSWORD -ErrorAction SilentlyContinue
    }
}
function Copy-Catalog([string]$name) {
    $dest = Join-Path $temp $name
    Copy-Item -LiteralPath $db -Destination $dest -Recurse
    return $dest
}
function Save-Manifest($m, [string]$dir) {
    [IO.File]::WriteAllText((Join-Path $dir 'manifest.json'), ($m | ConvertTo-Json -Depth 20), [Text.UTF8Encoding]::new($false))
}
function Read-Manifest([string]$dir) {
    Get-Content -LiteralPath (Join-Path $dir 'manifest.json') -Raw | ConvertFrom-Json
}
function Hash([string]$path) {
    (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Snapshot {
    $q = if ($provider -eq 'sqlserver') {
        "SET NOCOUNT ON; IF DB_NAME() <> 'dsf_business_test' OR ORIGINAL_LOGIN() <> 'dsf_test_migrator' THROW 51000,'Wrong target',1; SELECT * FROM core.historico_script ORDER BY id FOR JSON PATH, INCLUDE_NULL_VALUES; SELECT COUNT(*) FROM sys.tables WHERE name='$probe';"
    } else {
        "SELECT CASE WHEN current_database()='dsf_business_test' AND current_user='dsf_test_migrator' THEN 1 ELSE 1/0 END; SELECT coalesce(json_agg(h ORDER BY id)::text,'[]') FROM core.historico_script h; SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='core' AND c.relname='$probe';"
    }
    if ($provider -eq 'sqlserver') {
        try {
            $env:SQLCMDPASSWORD = $password;
            $r = Invoke-Native 'sqlcmd' @('-S', '.\SQLEXPRESS', '-d', 'dsf_business_test', '-U', 'dsf_test_migrator', '-C', '-b', '-y', '0', '-Q', $q)
        }
        finally {
            Remove-Item Env:SQLCMDPASSWORD -ErrorAction SilentlyContinue
        }
    } else {
        # Avoid constant-folded division by zero; connection target is fixed and checked separately.
        $q = $q.Replace("ELSE 1/0 END", "ELSE 0 END")
        try {
            $env:PGPASSWORD = $password;
            $r = Invoke-Native 'psql' @('-X', '-w', '-h', 'localhost', '-p', '5432', '-U', 'dsf_test_migrator', '-d', 'dsf_business_test', '-At', '-v', 'ON_ERROR_STOP=1', '-c', $q)
        }
        finally {
            Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
        }
    }
    if ($r.Code -ne 0) {
        throw "Snapshot query failed ($provider), exit $($r.Code)."
    }
    $lines = @($r.Text.Trim() -split '\r?\n' | ForEach-Object {$_.Trim()} | Where-Object {$_})
    if ($provider -eq 'postgresql' -and $lines[0] -ne '1') {
        throw 'Wrong snapshot target.'
    }
    if ($lines[-1] -ne '0') {
        throw 'Residual probe object detected; inspect manually.'
    }
    $begin = 0
    if ($provider -eq 'postgresql') { $begin = 1 }
    $json = ($lines[$begin..($lines.Count - 2)] -join '')
    $rows = ConvertFrom-Json $json
    $migrations = @($rows | Where-Object { $_.categoria -eq 1 })
    if ($migrations.Count -ne $baseline.scripts.Count) {
        throw 'Unexpected baseline history.'
    }
    foreach ($entry in $baseline.scripts) {
        $applied = @($migrations | Where-Object { $_.codigo_script -ceq $entry.code })
        if ($applied.Count -ne 1 -or $applied[0].resultado -ne 2 -or
            $applied[0].provedor -cne $provider -or $applied[0].checksum -cne $entry.providers.$provider.sha256) {
            throw "Unexpected history for $($entry.code)"
        }
    }
    return $json
}
foreach ($name in 'SQLCMDPASSWORD', 'PGPASSWORD', 'PGHOSTADDR', 'PGSERVICE', 'PGOPTIONS') {
    if (Test-Path "Env:$name") {
        throw "Inherited environment variable: $name"
    }
}
New-Item -ItemType Directory -Force -Path $temp, (Split-Path $report) | Out-Null
$baseline = Read-Manifest $db
$nextCode = 'MI{0:D5}' -f (1 + [int]$baseline.database_revision.Substring(2))
$official = @('manifest.json'; foreach ($entry in $baseline.scripts) {
    $entry.providers.sqlserver.path
    $entry.providers.postgresql.path
})
$hashes = @{};
foreach ($f in $official) {
    $hashes[$f] = Hash (Join-Path $db $f)
}
try {
    & dotnet build (Join-Path $root 'tools/DSF.DatabaseMigrator/DSF.DatabaseMigrator.csproj') --no-restore --tl:off
    if ($LASTEXITCODE -ne 0) {
        throw 'Build failed.'
    }
    if ($RepeatBaseline) {
        & dotnet test (Join-Path $root 'tests/DSF.DatabaseMigrator.Tests/DSF.DatabaseMigrator.Tests.csproj') --no-restore --verbosity quiet
        if ($LASTEXITCODE -ne 0) {
            throw 'Migrator unit tests failed.'
        }
    }
    foreach ($provider in 'sqlserver', 'postgresql') {
        $env:DSF_EXPECTED_TEST_ID = (Get-Content (Join-Path $root "_local/identity/$provider-test.uuid") -Raw).Trim()
        $probe = 'dsf_probe_' + $run
        $cred = Import-Clixml (Join-Path $env:LOCALAPPDATA "DSF/Business/secrets/$provider/test-migrator.xml")
        if ($cred -isnot [PSCredential] -or $cred.UserName -cne 'dsf_test_migrator') {
            throw 'Invalid credential.'
        }
        $password = $cred.GetNetworkCredential().Password
        $before = Snapshot
        if ($RepeatBaseline) {
            $expectedId = $env:DSF_EXPECTED_TEST_ID
            try {
                $env:DSF_EXPECTED_TEST_ID = [guid]::NewGuid().ToString()
                $r = Run-Migrator 'Plan' $db $password
                Check 'TM-identity-mismatch' ($r.Code -ne 0 -and $r.Text -match 'Persistent environment identity mismatch')
            } finally {
                $env:DSF_EXPECTED_TEST_ID = $expectedId
            }
            $r = Invoke-Native 'dotnet' @($dll, 'invalid', 'Validate', $db);
            Check 'TM01' ($r.Code -ne 0 -and $r.Text -match 'Invalid arguments')
            foreach ($envName in 'Dev', 'Prod') {
                $r = Invoke-Native 'powershell.exe' @('-NoProfile', '-NonInteractive', '-File', $wrapper, '-Provider', $provider, '-Environment', $envName, '-Mode', 'Plan')
                Check $(if ($envName -eq 'Dev') {
                    'TM02'
                } else {
                    'TM03'
                }) ($r.Code -ne 0 -and $r.Text -match 'ValidateSet|ParameterArgumentValidationError')
            }
            # Missing credential avoids intentionally triggering account lockout.
            $r = Run-Migrator 'Plan' $db '';
            Check 'TM04-missing' ($r.Code -ne 0 -and $r.Text -match 'Missing credential')
            $dir = Copy-Catalog "$provider-hash";
            Add-Content (Join-Path $dir "$provider/migrations/MI00001.sql") '-- probe'
            $r = Run-Migrator 'Validate' $dir '';
            Check 'TM05' ($r.Code -ne 0 -and $r.Text -match 'Checksum mismatch')
            $dir = Copy-Catalog "$provider-dependency";
            $m = Read-Manifest $dir;
            $m.scripts[0].dependencies = @('MI99999');
            Save-Manifest $m $dir
            $r = Run-Migrator 'Validate' $dir '';
            Check 'TM06' ($r.Code -ne 0 -and $r.Text -match 'Invalid dependency')
            $dir = Copy-Catalog "$provider-history";
            $m = Read-Manifest $dir;
            $file = Join-Path $dir "$provider/migrations/MI00001.sql";
            Add-Content $file '-- history probe';
            $m.scripts[0].providers.$provider.sha256 = Hash $file;
            Save-Manifest $m $dir
            $r = Run-Migrator 'Plan' $dir $password;
            Check 'TM07' ($r.Code -ne 0 -and $r.Text -match 'History mismatch')
            $dir = Copy-Catalog "$provider-rollback";
            $m = Read-Manifest $dir;
            $entry = [pscustomobject]@{
                code = $nextCode;
                category = 'MI';
                description = 'Rollback probe';
                dependencies = @($baseline.database_revision);
                transactional = $true;
                bootstrap = $false;
                providers = [pscustomobject]@{sqlserver = $null;postgresql = $null}
            }
            foreach ($p in 'sqlserver', 'postgresql') {
                $relative = "$p/migrations/$nextCode.sql";
                $file = Join-Path $dir $relative
                $sql = if ($p -eq 'sqlserver') {
                    "CREATE TABLE core.$probe (id int NOT NULL); THROW 51042, 'DSF rollback probe', 1;"
                } else {
                    "CREATE TABLE core.$probe (id integer NOT NULL); DO `$`$ BEGIN RAISE EXCEPTION USING ERRCODE='P0042', MESSAGE='DSF rollback probe'; END `$`$;"
                }
                [IO.File]::WriteAllText($file, $sql, [Text.UTF8Encoding]::new($false));
                $entry.providers.$p = [pscustomobject]@{path = $relative;sha256 = (Hash $file)}
            }
            $m.scripts = @($m.scripts) + @($entry);
            $m.database_revision = $nextCode;
            Save-Manifest $m $dir
            $r = Run-Migrator 'Plan' $dir $password;
            Check 'TM08-plan-only' ($r.Code -eq 0 -and $r.Text -match ("${nextCode}: PENDING"))
            $evidence = Join-Path $root "_local/reports/migrator-$run-$provider-rollback"
            New-Item -ItemType Directory $evidence -ErrorAction Stop | Out-Null
            Copy-Item (Join-Path $dir 'manifest.json') $evidence
            Copy-Item (Join-Path $dir "$provider/migrations/$nextCode.sql") $evidence
            $r.Text | Set-Content (Join-Path $evidence 'plan.log') -Encoding UTF8
            $r = Run-Migrator 'Apply' $dir $password;
            $expected = if ($provider -eq 'sqlserver') {
                'SQL error 51042'
            } else {
                'SQLSTATE P0042'
            }
            Check 'TM09' ($r.Code -ne 0 -and $r.Text -match $expected -and $r.Text -notmatch ("${nextCode}: SUCCESS"))
            Check 'TM10' ((Snapshot) -ceq $before)
            $r = Run-Migrator 'Plan' $db $password;
            Check 'TM12-after-failure' ($r.Code -eq 0 -and $r.Text -match 'MI00001: APPLIED')
        }
        if ($TestWrongPassword) {
            # One deliberately incorrect attempt; may count toward account lockout.
            $wrong = [guid]::NewGuid().ToString('N') + '!Aa9'
            $r = Run-Migrator 'Plan' $db $wrong
            $expected = if ($provider -eq 'sqlserver') {
                'SQL error 18456'
            } else {
                'SQLSTATE 28P01'
            }
            Check 'TM04-wrong-password' ($r.Code -ne 0 -and $r.Text -match $expected)
            $wrong = $null
        }
        # Hold the exact production migrator lock in a separate native session.
        $job = Start-Job -ArgumentList $provider, $cred -ScriptBlock {
            param($p, $credential)
            $ErrorActionPreference = 'Continue'
            $pw = $credential.GetNetworkCredential().Password
            try {
                if ($p -eq 'sqlserver') {
                    $env:SQLCMDPASSWORD = $pw
                    $q = "SET NOCOUNT ON; IF DB_NAME() <> 'dsf_business_test' OR ORIGINAL_LOGIN() <> 'dsf_test_migrator' THROW 51000,'Wrong target',1; DECLARE @r int; EXEC @r=sp_getapplock @Resource='DSF.DatabaseMigrator.v1',@LockMode='Exclusive',@LockOwner='Session',@LockTimeout=0; IF @r < 0 THROW 51001,'Lock unavailable',1; WAITFOR DELAY '00:00:30'; EXEC sp_releaseapplock @Resource='DSF.DatabaseMigrator.v1',@LockOwner='Session';"
                    & sqlcmd -S '.\SQLEXPRESS' -d dsf_business_test -U dsf_test_migrator -C -b -Q $q 2>&1 | Out-Null
                } else {
                    $env:PGPASSWORD = $pw
                    $q = "DO `$`$ BEGIN IF current_database() <> 'dsf_business_test' OR current_user <> 'dsf_test_migrator' THEN RAISE EXCEPTION 'Wrong target'; END IF; IF NOT pg_try_advisory_lock(447710001::bigint) THEN RAISE EXCEPTION 'Lock unavailable'; END IF; END `$`$; SELECT pg_sleep(30); SELECT pg_advisory_unlock(447710001::bigint);"
                    & psql -X -w -h localhost -p 5432 -U dsf_test_migrator -d dsf_business_test -At -v ON_ERROR_STOP=1 -c $q 2>&1 | Out-Null
                }
                [int]$LASTEXITCODE
            } finally {
                Remove-Item Env:SQLCMDPASSWORD, Env:PGPASSWORD -ErrorAction SilentlyContinue;
                $pw = $null
            }
        }
        try {
            # Poll lock availability using the migrator itself, never writing data.
            $deadline = [DateTime]::UtcNow.AddSeconds(20)
            $blocked = $false
            do {
                if ($job.State -in 'Failed', 'Stopped', 'Completed') {
                    break
                }
                $r = Run-Migrator 'Plan' $db $password
                if ($r.Code -ne 0 -and $r.Text -match 'Migration lock unavailable') {
                    $blocked = $true;
                    break
                }
                if ($r.Code -ne 0) {
                    throw 'Unexpected Plan failure during lock test.'
                }
                Start-Sleep -Milliseconds 300
            } while ([DateTime]::UtcNow -lt $deadline)
            Check 'TM11-lock-contention' $blocked
            if (-not (Wait-Job $job -Timeout 45)) {
                throw 'Lock holder did not finish.'
            }
            $jobResult = @(Receive-Job $job)
            if ($job.State -ne 'Completed' -or
                $jobResult.Count -ne 1 -or
                $jobResult[0] -ne 0) {
                throw 'Lock holder failed.'
            }
            $r = Run-Migrator 'Plan' $db $password
            Check 'TM12-lock-release' ($r.Code -eq 0 -and $r.Text -match 'MI00001: APPLIED')
        } finally {
            if ($job.State -eq 'Running') {
                Stop-Job $job
            }
            Remove-Job $job -Force
        }
        Check 'Final-history-preserved' ((Snapshot) -ceq $before)
        $password = $null;
        $cred.Password.Dispose();
        $cred = $null
    }
    foreach ($f in $official) {
        if ((Hash (Join-Path $db $f)) -cne $hashes[$f]) {
            throw 'Official file changed.'
        }
    }
    Write-Host 'Complementary suite passed. TM08 successful additional migration remains pending (isolated instance required).';
    if (!$TestWrongPassword) {
        Write-Host 'TM04 wrong password not requested.'
    }
} finally {
    Remove-Item Env:DSF_EXPECTED_TEST_ID -ErrorAction SilentlyContinue
    Remove-Item Env:DSF_MIGRATOR_PASSWORD, Env:SQLCMDPASSWORD, Env:PGPASSWORD -ErrorAction SilentlyContinue
    $password = $null
    if ($cred) {
        $cred.Password.Dispose()
    }
    $results | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $report -Encoding UTF8
    Write-Host "Report: $report"
    # Retain isolated catalogs for diagnosis; never delete database objects automatically.
}
