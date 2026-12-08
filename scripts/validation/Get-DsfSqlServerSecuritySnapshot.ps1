# DSF Business - SQL Server security snapshot
# Versao: 1.0.1
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidateSet('Before', 'After')][string]$Stage,
    [string]$Server = '.\SQLEXPRESS'
)
$ErrorActionPreference = 'Stop'
$root = Join-Path $env:LOCALAPPDATA 'DSF\Business\validation\idempotency'
$dir = Join-Path $root $Stage.ToLowerInvariant()
$file = Join-Path $dir 'sqlserver.json'
function Read-DsfRows {
    param([string]$Database, [string]$Sql)
    $builder = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
    $builder['Data Source'] = $Server
    $builder['Initial Catalog'] = $Database
    $builder['Integrated Security'] = $true
    $builder['Encrypt'] = $true
    $builder['TrustServerCertificate'] = $true
    $builder['Connect Timeout'] = 15
    $connection = New-Object System.Data.SqlClient.SqlConnection($builder.get_ConnectionString())
    try {
        $connection.Open()
        $command = $connection.CreateCommand()
        $command.CommandText = $Sql
        $command.CommandTimeout = 30
        $reader = $command.ExecuteReader()
        try {
            while ($reader.Read()) {
                $row = [ordered]@{}
                for ($i = 0; $i -lt $reader.FieldCount; $i++) {
                    $value = $reader.GetValue($i)
                    if ($value -is [DBNull]) {
                        $value = $null
                    }
                    elseif ($value -is [datetime]) {
                        $value = $value.ToString('o', [Globalization.CultureInfo]::InvariantCulture)
                    }
                    elseif ($value -is [byte[]]) {
                        $value = [BitConverter]::ToString($value).Replace('-', '')
                    }
                    $row[$reader.GetName($i)] = $value
                }
                [pscustomobject]$row
            }
        } finally {
            $reader.Dispose();
            $command.Dispose()
        }
    } finally {
        $connection.Dispose()
    }
}
try {
    if (Test-Path -LiteralPath $file) {
        throw 'Snapshot ja existente. Nenhum arquivo sobrescrito.'
    }
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
        throw 'Diretorio de evidencias inexistente.'
    }
    $admin = @(Read-DsfRows master "SELECT IS_SRVROLEMEMBER('sysadmin') AS admin")
    if ($admin.Count -ne 1 -or $admin[0].admin -ne 1) {
        throw 'Captura exige visibilidade administrativa sysadmin.'
    }
    $names = "'dsf_dev_migrator','dsf_dev_app','dsf_test_migrator','dsf_test_app'"
    $logins = @(Read-DsfRows master @"
SELECT name, principal_id, sid, type_desc, create_date, is_disabled,
 default_database_name, default_language_name, is_policy_checked, is_expiration_checked,
 CONVERT(datetime2, LOGINPROPERTY(name,'PasswordLastSetTime')) AS password_last_set
FROM sys.sql_logins WHERE name IN ($names) ORDER BY name;
"@)
    if ($logins.Count -ne 4) {
        throw 'Esperados quatro logins tecnicos.'
    }
    $serverRoles = @(Read-DsfRows master @"
SELECT m.name AS membro,r.name AS role_name
FROM sys.server_role_members x JOIN sys.server_principals m ON m.principal_id=x.member_principal_id
JOIN sys.server_principals r ON r.principal_id=x.role_principal_id
WHERE m.name IN ($names) ORDER BY m.name,r.name;
"@)
    $serverPermissions = @(Read-DsfRows master @"
SELECT p.name AS principal_name,x.class_desc,x.major_id,x.permission_name,x.state_desc,g.name AS grantor
FROM sys.server_permissions x JOIN sys.server_principals p ON p.principal_id=x.grantee_principal_id
JOIN sys.server_principals g ON g.principal_id=x.grantor_principal_id
WHERE p.name IN ($names,'public') ORDER BY p.name,x.class,x.major_id,x.permission_name,x.state,g.name;
"@)
    $databases = @()
    foreach ($environment in @('dev', 'test')) {
        $db = "dsf_business_$environment"
        $users = "'dsf_${environment}_migrator','dsf_${environment}_app'"
        $info = @(Read-DsfRows master "SELECT name,database_id,create_date,owner_sid,collation_name,containment_desc,is_trustworthy_on,is_db_chaining_on FROM sys.databases WHERE name=N'$db';")
        if ($info.Count -ne 1) {
            throw "Banco ausente: $db"
        }
        $principals = @(Read-DsfRows $db @"
SELECT name,principal_id,sid,type_desc,authentication_type_desc,default_schema_name,create_date,owning_principal_id
FROM sys.database_principals WHERE name IN ($users,'dsf_migrator','dsf_app','public') ORDER BY name;
"@)
        if ($principals.Count -ne 5) {
            throw "Principais esperados ausentes: $db"
        }
        $memberships = @(Read-DsfRows $db @"
SELECT m.name AS membro,r.name AS role_name FROM sys.database_role_members x
JOIN sys.database_principals m ON m.principal_id=x.member_principal_id
JOIN sys.database_principals r ON r.principal_id=x.role_principal_id
ORDER BY m.name,r.name;
"@)
        $permissions = @(Read-DsfRows $db @"
SELECT p.name AS principal_name,x.class_desc,x.major_id,x.minor_id,x.permission_name,x.state_desc,g.name AS grantor
FROM sys.database_permissions x JOIN sys.database_principals p ON p.principal_id=x.grantee_principal_id
JOIN sys.database_principals g ON g.principal_id=x.grantor_principal_id
ORDER BY p.name,x.class,x.major_id,x.minor_id,x.permission_name,x.state,g.name;
"@)
        $effective = @()
        foreach ($user in @("dsf_${environment}_migrator", "dsf_${environment}_app")) {
            $effective += @(Read-DsfRows $db @"
EXECUTE AS USER = '$user';
BEGIN TRY
 SELECT USER_NAME() AS usuario,permission_name FROM sys.fn_my_permissions(NULL,'DATABASE') ORDER BY permission_name;
 REVERT;
END TRY
BEGIN CATCH
 REVERT;
 THROW;
END CATCH;
"@)
        }
        $databases += [pscustomobject][ordered]@{
            database = $info[0];
            principals = $principals;
            memberships = $memberships;
            permissions = $permissions;
            effective_permissions = $effective
        }
        Write-Host "[OK] $db" -ForegroundColor Green
    }
    $snapshot = [pscustomobject][ordered]@{
        format_version = 1;
        provider = 'sqlserver';
        server = $Server;
        logins = $logins;
        server_memberships = $serverRoles;
        server_permissions = $serverPermissions;
        databases = $databases
    }
    $json = ConvertTo-Json -InputObject $snapshot -Depth 15
    $bytes = [Text.Encoding]::UTF8.GetBytes($json)
    $stream = [IO.File]::Open($file, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try {
        $stream.Write($bytes, 0, $bytes.Length)
    } finally {
        $stream.Dispose()
    }
    Write-Host "[OK] Snapshot: $file" -ForegroundColor Green
    Write-Host 'Logins: 4 | Bancos: 2' -ForegroundColor Green
    exit 0
} catch {
    Write-Host "[FALHA] $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
