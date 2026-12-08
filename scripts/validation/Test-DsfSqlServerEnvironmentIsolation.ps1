# DSF Business Starter Kit - v1.1.0
[CmdletBinding()]
param([string]$Server = '.\SQLEXPRESS')
$ErrorActionPreference = 'Stop'
$root = Join-Path $env:LOCALAPPDATA 'DSF\Business\secrets\sqlserver'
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
function Invoke-Probe($Identity, [ValidateSet('Own', 'Cross', 'Use')][string]$Mode) {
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
    Assert-DsfExecutionTarget -Provider SqlServer -Environment $source -Server $Server -Database $Identity.Own -Operation Isolation
    Assert-DsfCredentialIdentity -Environment $source -Role $role -UserName $Identity.User
    if ($Mode -ne 'Own') {
        Assert-DsfIsolationProbe -Provider SqlServer -SourceEnvironment $source -TargetEnvironment $target -Server $Server -Database $Identity.Other -Role $role -UserName $Identity.User
    }
    $Database = if ($Mode -ceq 'Cross') {
        $Identity.Other
    } else {
        $Identity.Own
    }
    $Username = $Identity.User
    $machine = [System.Environment]::MachineName.ToUpperInvariant().Replace("'", "''")
    $guard = @"
SET NOCOUNT ON;
IF ISNULL(UPPER(CONVERT(nvarchar(128), SERVERPROPERTY('MachineName'))), N'') COLLATE Latin1_General_100_BIN2 <> N'$machine'
 OR ISNULL(UPPER(CONVERT(nvarchar(128), SERVERPROPERTY('InstanceName'))), N'') COLLATE Latin1_General_100_BIN2 <> N'SQLEXPRESS'
 THROW 51101, 'DSF-GUARD: Server mismatch.', 1;
IF ISNULL(DB_NAME(), N'') COLLATE Latin1_General_100_BIN2 <> N'$Database'
 THROW 51100, 'DSF-GUARD: Database mismatch.', 1;
"@
    if ($Mode -ceq 'Cross') {
        # A successful cross login is itself a failure; do not run a payload.
        $Query = $guard + "`nTHROW 51105, 'DSF-GUARD: Unexpected cross connection.', 1;"
    } else {
        $Query = $guard + @"

IF ISNULL(ORIGINAL_LOGIN(), N'') COLLATE Latin1_General_100_BIN2 <> N'$Username'
 OR ISNULL(SUSER_SNAME(), N'') COLLATE Latin1_General_100_BIN2 <> N'$Username'
 OR ISNULL(USER_NAME(), N'') COLLATE Latin1_General_100_BIN2 <> N'$Username'
 THROW 51102, 'DSF-GUARD: Credential identity mismatch.', 1;
IF CASE WHEN IS_SRVROLEMEMBER('sysadmin') = 0
          AND IS_SRVROLEMEMBER('securityadmin') = 0
          AND IS_SRVROLEMEMBER('serveradmin') = 0
          AND IS_SRVROLEMEMBER('setupadmin') = 0
          AND IS_SRVROLEMEMBER('processadmin') = 0
          AND IS_SRVROLEMEMBER('diskadmin') = 0
          AND IS_SRVROLEMEMBER('dbcreator') = 0
          AND IS_SRVROLEMEMBER('bulkadmin') = 0
          AND IS_ROLEMEMBER('db_owner') = 0
          AND IS_ROLEMEMBER('db_securityadmin') = 0
          AND HAS_PERMS_BY_NAME(NULL, NULL, 'CONTROL SERVER') = 0
          AND HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'CONTROL') = 0
          AND HAS_PERMS_BY_NAME(NULL, NULL, 'ALTER ANY LOGIN') = 0
          AND HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'ALTER ANY USER') = 0
          AND HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'ALTER ANY ROLE') = 0
         THEN 0 ELSE 1 END = 1
    THROW 51103, 'DSF-GUARD: Privileged or indeterminate session.', 1;
"@
        if ($Mode -ceq 'Own') {
            $Query += "`nSELECT 'DSF_OK|' + DB_NAME() + '|' + ORIGINAL_LOGIN();"
        } else {
            $Query += "`nEXEC sys.sp_executesql N'USE [$($Identity.Other)];'; THROW 51105, 'DSF-GUARD: Unexpected cross USE.', 1;"
        }
    }
    $credential = $null
    try {
        $credential = Import-Clixml -LiteralPath (Join-Path $root $Identity.File)
        if ($credential -isnot [System.Management.Automation.PSCredential]) {
            throw 'Invalid DPAPI credential.'
        }
        Assert-DsfCredentialIdentity -Environment $source -Role $role -UserName $credential.UserName
        $env:SQLCMDPASSWORD = $credential.GetNetworkCredential().Password
        $ErrorActionPreference = 'Continue'
        $output = @(& $script:sqlcmd -S $Server -U $Identity.User -d $Database -b -x -r 1 -l 10 -t 15 -h -1 -W -Q $Query 2>&1)
        $code = $LASTEXITCODE
        return @{ Code = $code; Text = (($output | ForEach-Object { $_.ToString() }) -join "`n") }
    } finally {
        Remove-Item Env:SQLCMDPASSWORD -ErrorAction SilentlyContinue
        if ($credential -is [System.Management.Automation.PSCredential]) {
            $credential.Password.Dispose()
        }
    }
}
function Test-Own($Identity) {
    $r = Invoke-Probe $Identity Own
    $expected = 'DSF_OK|' + $Identity.Own + '|' + $Identity.User
    return ($r.Code -eq 0 -and @($r.Text -split '\r?\n' | Where-Object {
        $_.Trim() -ceq $expected
    }).Count -eq 1)
}
$results = @()
try {
    if (Test-Path Env:SQLCMDPASSWORD) {
        throw 'SQLCMDPASSWORD already exists. Clear it before running.'
    }
    $GuardPath = Join-Path $PSScriptRoot '..\common\DsfEnvironmentGuard.psm1'
    Import-Module -Name $GuardPath -Force -ErrorAction Stop
    Assert-DsfExecutionTarget -Provider SqlServer -Environment Dev -Server $Server -Database 'dsf_business_dev' -Operation Isolation
    $script:sqlcmd = (Get-Command sqlcmd.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
    foreach ($i in $identities) {
        if (!(Test-Path -LiteralPath (Join-Path $root $i.File) -PathType Leaf)) {
            throw "Missing credential: $($i.File)"
        }
    }
    for ($phase = 0; $phase -lt 3; $phase++) {
        for ($n = 0; $n -lt 4; $n++) {
            $i = $identities[$n];
            $id = 'TI{0:00}' -f ($phase * 4 + $n + 1);
            $ok = $false
            $operation = @('Own connection', 'Cross connection', 'Cross USE')[$phase]
            if ($phase -eq 0) {
                $ok = Test-Own $i
            }
            elseif ($results[$n].Passed -and (Test-Own $i)) {
                if ($phase -eq 1) {
                    $r = Invoke-Probe $i Cross
                    # ODBC may omit the numeric server error for login failures.
                    $target = [regex]::Escape($i.Other)
                    $quotedTarget = '["'']' + $target + '["'']'
                    $denial = '(?i)(?:cannot open database\s+' + $quotedTarget + '\s+requested by the login|n[\u00e3a]o (?:foi poss[\u00edi]vel|[\u00e9e] poss[\u00edi]vel) abrir o banco de dados\s+' + $quotedTarget + '\s+solicitado pelo logon)'
                    $numericDenial = '(?im)\b(?:Msg|Mensagem|Error|Erro)\s*[: ]?\s*4060\b'
                    $ok = ($r.Code -ne 0 -and $r.Text -notmatch 'DSF-GUARD:' -and ($r.Text -match $denial -or $r.Text -match $numericDenial) -and (Test-Own $i))
                } else {
                    $r = Invoke-Probe $i Use
                    $ok = ($r.Code -ne 0 -and $r.Text -notmatch 'DSF-GUARD:' -and $r.Text -match '(?im)\b(?:Msg|Mensagem)\s+916\b' -and (Test-Own $i))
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
            } else {
                Write-Host "[FAIL] $id $($i.User) $operation - unexpected or unconfirmed result" -ForegroundColor Red
            }
        }
    }
    $results | Format-Table -AutoSize
    $passed = @($results | Where-Object Passed).Count
    Write-Host "Passed: $passed/12"
    if ($passed -ne 12 -or (Test-Path Env:SQLCMDPASSWORD)) {
        exit 1
    }
    exit 0
} catch {
    if ($_.Exception.Message -like 'DSF-GUARD:*') {
        Write-Host $_.Exception.Message -ForegroundColor Red
    }
    Write-Host '[FAIL] Isolation executor could not complete. Check configuration and credentials locally.' -ForegroundColor Red
    exit 1
}
