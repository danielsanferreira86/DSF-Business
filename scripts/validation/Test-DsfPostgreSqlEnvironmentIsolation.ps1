# DSF Business Starter Kit - v1.1.0
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$identities = @(
    @{
        User = 'dsf_dev_migrator';
        File = 'dev-migrator.xml';
        Own = 'dsf_business_dev';
        Other = 'dsf_business_test'
    },
    @{
        User = 'dsf_dev_app';
        File = 'dev-app.xml';
        Own = 'dsf_business_dev';
        Other = 'dsf_business_test'
    },
    @{
        User = 'dsf_test_migrator';
        File = 'test-migrator.xml';
        Own = 'dsf_business_test';
        Other = 'dsf_business_dev'
    },
    @{
        User = 'dsf_test_app';
        File = 'test-app.xml';
        Own = 'dsf_business_test';
        Other = 'dsf_business_dev'
    }
)
function Invoke-Probe($Identity, [string]$Database) {
    if ($Database -notin @('dsf_business_dev', 'dsf_business_test')) {
        throw 'Database not allowed.'
    }
    if (Test-Path Env:PGPASSWORD) {
        throw 'PGPASSWORD already exists.'
    }
    $source = if ($Identity.Own -ceq 'dsf_business_dev') {
        'Dev'
    } else {
        'Test'
    }
    $target = if ($source -ceq 'Dev') {
        'Test'
    } else {
        'Dev'
    }
    $role = if ($Identity.User.EndsWith('_migrator')) {
        'Migrator'
    } else {
        'App'
    }
    Assert-DsfExecutionTarget -Provider PostgreSql -Environment $source -Server localhost -Port 5432 -Database $Identity.Own -Operation Isolation
    if ($Database -cne $Identity.Own) {
        Assert-DsfIsolationProbe -Provider PostgreSql -SourceEnvironment $source -TargetEnvironment $target -Server localhost -Port 5432 -Database $Database -Role $role -UserName $Identity.User
    }
    $credential = $null
    try {
        $credential = Import-Clixml -LiteralPath (Join-Path $root $Identity.File)
        if ($credential -isnot [PSCredential] -or
            $credential.UserName -cne $Identity.User -or
            $credential.Password.Length -eq 0) {
            throw 'Invalid credential.'
        }
        Assert-DsfCredentialIdentity -Environment $source -Role $role -UserName $credential.UserName
        $env:PGPASSWORD = $credential.GetNetworkCredential().Password
        $ErrorActionPreference = 'Continue'
        if ($Database -cne $Identity.Own) {
            $query = "DO `$$`$ BEGIN RAISE EXCEPTION 'DSF-GUARD: Unexpected cross connection'; END; `$$`$;"
        } else {
            $query = @'
SELECT CASE WHEN (inet_server_addr() IN ('127.0.0.1'::inet, '::1'::inet)
    AND inet_server_port() = 5432
    AND EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = current_user AND rolcanlogin)
    AND NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles r WHERE pg_catalog.pg_has_role(current_user, r.oid, 'MEMBER') AND (r.rolsuper OR r.rolcreaterole OR r.rolcreatedb OR r.rolreplication OR r.rolbypassrls OR r.rolname IN ('pg_read_all_data','pg_write_all_data','pg_read_server_files','pg_write_server_files','pg_execute_server_program','pg_signal_backend','pg_checkpoint','pg_maintain','pg_create_subscription')))
    AND NOT EXISTS (SELECT 1 FROM pg_catalog.pg_database d WHERE d.datname = current_database() AND pg_catalog.pg_has_role(current_user, d.datdba, 'MEMBER'))) IS TRUE THEN 'DSF_OK|' || current_database() || '|' || session_user || '|' || current_user ELSE 'DSF-GUARD: Endpoint or privilege mismatch' END;
'@
        }
        $output = @(& $psql -h localhost -p 5432 -U $Identity.User -d $Database -w -X -q -t -A -v ON_ERROR_STOP=1 -c $query 2>&1)
        $code = $LASTEXITCODE
        return @{ Code = $code; Text = (($output | ForEach-Object { $_.ToString() }) -join "`n") }
    } finally {
        Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
        if ($credential -is [PSCredential]) {
            $credential.Password.Dispose()
        }
    }
}
function Test-Own($Identity) {
    $r = Invoke-Probe $Identity $Identity.Own
    $expected = "DSF_OK|$($Identity.Own)|$($Identity.User)|$($Identity.User)"
    return ($r.Code -eq 0 -and @($r.Text -split '\r?\n' | Where-Object {
        $_.Trim() -ceq $expected
    }).Count -eq 1)
}
function Test-Denial($Result, [string]$Database) {
    $target = '["'']' + [regex]::Escape($Database) + '["'']'
    # Match the specific database ACL denial, not generic authentication errors.
    # The localized word may contain mojibake from native stderr decoding.
    # Require the complete denial phrase, exact target and CONNECT detail.
    $pattern = '(?im)FATAL:\s*(?:permission denied for database\s+' + $target + '|permiss[^\r\n]{1,4}o negada para (?:o )?banco de dados\s+' + $target + '|permiss[^\r\n]{1,4}o negada para (?:a )?base de dados\s+' + $target + ')\s*(?:\r?$)'
    $detail = '(?im)(?:DETAIL:\s*User does not have CONNECT privilege\.|DETALHE:\s*Usu[^\r\n]{1,4}rio n[^\r\n]{1,4}o tem privil[^\r\n]{1,4}gio CONNECT\.)'
    return ($Result.Code -eq 2 -and $Result.Text -notmatch 'DSF-GUARD:' -and $Result.Text -match $pattern -and $Result.Text -match $detail)
}
$results = @()
try {
    if ($env:OS -ne 'Windows_NT') {
        throw 'Windows and DPAPI required.'
    }
    if (Test-Path Env:PGPASSWORD) {
        throw 'PGPASSWORD already exists. Clear it before running.'
    }
    Import-Module -Name (Join-Path $PSScriptRoot '..\common\DsfEnvironmentGuard.psm1') -Force -ErrorAction Stop
    $root = Join-Path $env:LOCALAPPDATA 'DSF\Business\secrets\postgresql'
    $psql = (Get-Command psql.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
    # Reject inherited connection overrides that could redirect the probe or change its identity.
    foreach ($name in @('PGHOSTADDR', 'PGSERVICE', 'PGOPTIONS')) {
        if (Test-Path "Env:$name") {
            throw "Unexpected connection override: $name"
        }
    }
    foreach ($i in $identities) {
        if (-not (Test-Path -LiteralPath (Join-Path $root $i.File) -PathType Leaf)) {
            throw "Missing credential: $($i.File)"
        }
    }
    for ($phase = 0; $phase -lt 2; $phase++) {
        for ($n = 0; $n -lt 4; $n++) {
            $i = $identities[$n]
            $id = 'TI{0:00}' -f ($phase * 4 + $n + 1)
            $operation = @('Own connection', 'Cross connection')[$phase]
            $ok = $false
            if ($phase -eq 0) {
                $ok = Test-Own $i
            }
            elseif ($results[$n].Passed -and (Test-Own $i)) {
                $r = Invoke-Probe $i $i.Other
                $denied = Test-Denial $r $i.Other
                $revalidated = Test-Own $i
                $ok = ($denied -and $revalidated)
                if (-not $ok) {
                    Write-Host "Diagnostic: target=$($i.Other); exit=$($r.Code); specific_denial=$denied; own_revalidated=$revalidated" -ForegroundColor Yellow
                }
            }
            $results += [pscustomobject]@{
                ID = $id;
                Login = $i.User;
                Operation = $operation;
                Passed = [bool]$ok
            }
            if ($ok) {
                Write-Host "[OK] $id $($i.User) $operation" -ForegroundColor Green
            }
            else {
                Write-Host "[FAIL] $id $($i.User) $operation - unexpected or unconfirmed result" -ForegroundColor Red
            }
        }
    }
    $results | Format-Table -AutoSize
    $passed = @($results | Where-Object Passed).Count
    Write-Host "Passed: $passed/8"
    if ($passed -ne 8 -or (Test-Path Env:PGPASSWORD)) {
        exit 1
    }
    exit 0
} catch {
    Write-Host '[FAIL] Isolation executor could not complete. Check configuration and credentials locally.' -ForegroundColor Red
    exit 1
}
