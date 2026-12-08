# DSF Business Starter Kit - Validation Manager v1.0.0
[CmdletBinding()]
param(
    [ValidateSet('Quick', 'Guard', 'SqlServer', 'PostgreSql', 'Full', 'FoundationTest')][string]$Mode='Quick',
    [ValidateSet('Guard', 'SqlConnections', 'PgConnections', 'SqlDev', 'SqlTest', 'PgDev', 'PgTest', 'SqlIsolation', 'PgIsolation')][string[]]$Suite
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$catalog = @(
    @{
        Id = 'Guard';
        File = 'Test-DsfEnvironmentGuard.ps1';
        Args = @();
        Count = 152
    },
    @{
        Id = 'SqlConnections';
        File = 'Test-DsfDatabaseConnections.ps1';
        Args = @('-Provider', 'SqlServer');
        Count = 4
    },
    @{
        Id = 'PgConnections';
        File = 'Test-DsfDatabaseConnections.ps1';
        Args = @('-Provider', 'PostgreSql');
        Count = 4
    },
    @{
        Id = 'SqlDev';
        File = 'Test-DsfSqlServerPermissions.ps1';
        Args = @('-Environment', 'Dev');
        Count = 20
    },
    @{
        Id = 'SqlTest';
        File = 'Test-DsfSqlServerPermissions.ps1';
        Args = @('-Environment', 'Test');
        Count = 20
    },
    @{
        Id = 'PgDev';
        File = 'Test-DsfPostgreSqlPermissions.ps1';
        Args = @('-Environment', 'Dev');
        Count = 20
    },
    @{
        Id = 'PgTest';
        File = 'Test-DsfPostgreSqlPermissions.ps1';
        Args = @('-Environment', 'Test');
        Count = 20
    },
    @{
        Id = 'SqlIsolation';
        File = 'Test-DsfSqlServerEnvironmentIsolation.ps1';
        Args = @();
        Count = 12
    },
    @{
        Id = 'PgIsolation';
        File = 'Test-DsfPostgreSqlEnvironmentIsolation.ps1';
        Args = @();
        Count = 8
    }
)
if ($Mode -eq 'FoundationTest') {
    $catalog += @(
        @{ Id = 'Diagnostics'; File = 'Test-DsfLocalizedDiagnostics.ps1'; Args = @(); Count = 1 }
        @{ Id = 'Structure'; File = 'Test-DsfDatabaseStructure.ps1'; Args = @('-RequireSeeds'); Count = 1 }
        @{ Id = 'PoolSql'; File = '../database/Invoke-DsfDatabaseMigrator.ps1'; Args = @('-Provider','SqlServer','-Environment','Test','-Mode','AuditPool'); Count = 1 }
        @{ Id = 'PoolPg'; File = '../database/Invoke-DsfDatabaseMigrator.ps1'; Args = @('-Provider','PostgreSql','-Environment','Test','-Mode','AuditPool'); Count = 1 }
        @{ Id = 'Migrator'; File = 'Test-DsfDatabaseMigrator.ps1'; Args = @('-RepeatBaseline'); Count = 1 }
        @{ Id = 'Semantics'; File = 'Test-DsfDatabaseSemantics.ps1'; Args = @('-Provider', 'All', '-Suite', 'All'); Count = 1 }
        @{ Id = 'Concurrency'; File = 'Test-DsfDatabaseConcurrency.ps1'; Args = @('-Provider', 'All', '-Suite', 'All'); Count = 1 }
    )
}
$variables = @('SQLCMDPASSWORD', 'PGPASSWORD', 'DSF_DEV_MIGRATOR_PASSWORD', 'DSF_DEV_APP_PASSWORD', 'DSF_TEST_MIGRATOR_PASSWORD', 'DSF_TEST_APP_PASSWORD', 'PGHOSTADDR', 'PGSERVICE', 'PGOPTIONS', 'PGCONNECT_TIMEOUT')
function Assert-CleanEnvironment {
    foreach ($name in $variables) {
        if (Test-Path "Env:$name") {
            throw "Unexpected environment variable: $name"
        }
    }
}
function Get-CredentialSnapshot {
    $root = Join-Path $env:LOCALAPPDATA 'DSF\Business\secrets'
    $files = if ($Mode -eq 'FoundationTest') {
        foreach ($provider in 'sqlserver','postgresql') {
            foreach ($role in 'migrator','app') {
                Get-Item -LiteralPath (Join-Path $root "$provider/test-$role.xml") -ErrorAction Stop
            }
        }
    } else {
        @(Get-ChildItem -LiteralPath $root -Filter '*.xml' -File -Recurse | Sort-Object FullName)
    }
    if ($Mode -ne 'FoundationTest' -and $files.Count -ne 9) {
        throw 'Expected nine credential files.'
    }
    foreach ($f in $files) {
        [pscustomobject]@{
            File = $f.FullName.Substring($root.Length);
            Length = $f.Length;
            Created = $f.CreationTimeUtc.ToString('o');
            Modified = $f.LastWriteTimeUtc.ToString('o');
            Hash = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
        }
    }
}
$ids = @();
$results = @();
$failed = $false;
$mutex = $null;
$locked = $false;
$before = $null;
$credentialStatus = 'Not requested';
$watch = [Diagnostics.Stopwatch]::StartNew()
try {
    if ($env:OS -ne 'Windows_NT') {
        throw 'Windows required.'
    }
    if ($Mode -ne 'Quick' -and $PSBoundParameters.ContainsKey('Suite')) {
        throw 'Suite is only allowed in Quick mode.'
    }
    $ids = switch ($Mode) {
        Quick {
            if (-not $Suite) {
                throw 'Quick requires -Suite.'
            };
            $Suite
        }
        FoundationTest {
            'Guard'; 'SqlTest'; 'PgTest'; 'Diagnostics'; 'Structure'; 'PoolSql'; 'PoolPg'; 'Migrator'; 'Semantics'; 'Concurrency'
        }
        Guard {
            'Guard'
        }
        SqlServer {
            'Guard';
            'SqlConnections';
            'SqlDev';
            'SqlTest';
            'SqlIsolation'
        }
        PostgreSql {
            'Guard';
            'PgConnections';
            'PgDev';
            'PgTest';
            'PgIsolation'
        }
        Full {
            $catalog | ForEach-Object {$_.Id}
        }
    }
    $selected = @($catalog | Where-Object {$_.Id -in $ids})
    Assert-CleanEnvironment
    $mutex = New-Object System.Threading.Mutex($false, 'Local\DSF.Business.Validation')
    $locked = $mutex.WaitOne(0)
    if (-not $locked) {
        throw 'Another validation manager is running.'
    }
    $exe = Join-Path $PSHOME 'powershell.exe'
    if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) {
        throw 'Run from Windows PowerShell 5.1.'
    }
    $paths = @($PSCommandPath; (Join-Path $PSScriptRoot '..\common\DsfEnvironmentGuard.psm1'); foreach ($s in $selected) {
        Join-Path $PSScriptRoot $s.File
    }) | Select-Object -Unique
    foreach ($path in $paths) {
        $tokens = $null;
        $errors = $null
        $null = [System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path -LiteralPath $path).Path, [ref]$tokens, [ref]$errors)
        if (@($errors).Count -gt 0) {
            throw "Syntax errors: $path"
        }
    }
    Write-Host '[OK] Syntax validation.' -ForegroundColor Green
    if ($Mode -in @('SqlServer', 'PostgreSql', 'Full', 'FoundationTest')) {
        $before = @(Get-CredentialSnapshot);
        $credentialStatus = 'Pending'
    }
    foreach ($s in $selected) {
        Assert-CleanEnvironment
        $path = Join-Path $PSScriptRoot $s.File
        $argsForChild = @($s.Args)
        $timer = [Diagnostics.Stopwatch]::StartNew()
        Write-Host "`n=== $($s.Id) ===" -ForegroundColor Cyan
        & $exe -NoProfile -NonInteractive -File $path @argsForChild
        $code = $LASTEXITCODE
        $timer.Stop()
        $ok = ($code -eq 0)
        $results += [pscustomobject]@{
            Suite = $s.Id;
            Expected = $s.Count;
            ExitCode = $code;
            Status = $(if ($ok) {
                'PASS'
            } else {
                'FAIL'
            });
            Seconds = [math]::Round($timer.Elapsed.TotalSeconds, 2)
        }
        if (-not $ok) {
            $failed = $true;
            break
        }
    }
} catch {
    $failed = $true;
    Write-Host "[FAIL] $($_.Exception.Message)" -ForegroundColor Red
}
finally {
    try {
        Assert-CleanEnvironment;
        Write-Host '[OK] Parent environment clean.'
    } catch {
        $failed = $true;
        Write-Host "[FAIL] $($_.Exception.Message)"
    }
    if ($null -ne $before) {
        try {
            $after = @(Get-CredentialSnapshot)
            if ((ConvertTo-Json -InputObject $before -Depth 4 -Compress) -cne (ConvertTo-Json -InputObject $after -Depth 4 -Compress)) {
                throw 'Credential snapshot changed.'
            }
            $credentialStatus = 'PASS';
            Write-Host "[OK] $($after.Count) encrypted credential files unchanged."
        } catch {
            $failed = $true;
            $credentialStatus = 'FAIL';
            Write-Host '[FAIL] Credential integrity check.'
        }
    }
    if ($locked) {
        $mutex.ReleaseMutex()
    };
    if ($null -ne $mutex) {
        $mutex.Dispose()
    }
}
$watch.Stop()
$results | Format-Table -AutoSize
$expected = 0;
$confirmed = 0
foreach ($s in $catalog) {
    if ($s.Id -in $ids) {
        $expected += $s.Count
    }
}
foreach ($r in $results) {
    if ($r.Status -eq 'PASS') {
        $confirmed += $r.Expected
    }
}
Write-Host "Mode: $Mode | Tests in successful suites: $confirmed/$expected | Seconds: $([math]::Round($watch.Elapsed.TotalSeconds,2))"
Write-Host "Credential integrity: $credentialStatus"
if ($failed -or
    $confirmed -ne $expected -or
    $expected -eq 0) {
    exit 1
}
exit 0
