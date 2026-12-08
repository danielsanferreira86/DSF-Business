
<#
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script    : Test-DsfDatabaseConnections
 Categoria : Validacao
 Descricao : Teste real das credenciais tecnicas
 Autor     : Daniel S Ferreira
 Data      : 2026-12-04
 Versao    : 1.2.0
============================================================
#>

param(
    [ValidateSet("All", "SqlServer", "PostgreSql")]
    [string]$Provider = "All",

    [ValidateSet("All", "Dev", "Test")]
    [string]$Environment = "All"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ==========================================================
# 1. Configuracoes
# ==========================================================

if ($env:OS -ne "Windows_NT") {
    throw "Este script requer Windows e DPAPI."
}

if ($Provider -in @("All", "PostgreSql")) {
    foreach ($name in @('PGHOSTADDR', 'PGSERVICE', 'PGOPTIONS')) {
        if (Test-Path "Env:$name") {
            throw "DSF-GUARD: Unexpected connection override: $name"
        }
    }
}

Import-Module -Name (Join-Path $PSScriptRoot '..\common\DsfEnvironmentGuard.psm1') -Force -ErrorAction Stop
if ($Provider -in @("All", "SqlServer")) {
    $GuardPath = Join-Path $PSScriptRoot "..\common\DsfEnvironmentGuard.psm1"
    Import-Module -Name $GuardPath -Force -ErrorAction Stop
    $ExpectedSqlServer = [System.Environment]::MachineName.ToUpperInvariant() + '\SQLEXPRESS'
}

$SqlServerInstance = ".\SQLEXPRESS"

$PostgreSqlHost = "localhost"
$PostgreSqlPort = 5432

$SecretRoot = Join-Path $env:LOCALAPPDATA `
    "DSF\Business\secrets"

$AllowedDatabases = @(
    "dsf_business_dev",
    "dsf_business_test"
)

$Tests = @(
    @{
        Id = "TC01";
        Provider = "SqlServer";
        Environment = "Dev";
        Profile = "migrator"
    },
    @{
        Id = "TC02";
        Provider = "SqlServer";
        Environment = "Dev";
        Profile = "app"
    },
    @{
        Id = "TC03";
        Provider = "SqlServer";
        Environment = "Test";
        Profile = "migrator"
    },
    @{
        Id = "TC04";
        Provider = "SqlServer";
        Environment = "Test";
        Profile = "app"
    },
    @{
        Id = "TC05";
        Provider = "PostgreSql";
        Environment = "Dev";
        Profile = "migrator"
    },
    @{
        Id = "TC06";
        Provider = "PostgreSql";
        Environment = "Dev";
        Profile = "app"
    },
    @{
        Id = "TC07";
        Provider = "PostgreSql";
        Environment = "Test";
        Profile = "migrator"
    },
    @{
        Id = "TC08";
        Provider = "PostgreSql";
        Environment = "Test";
        Profile = "app"
    }
)

$SelectedTests = @(
    $Tests | Where-Object {
        ($Provider -eq "All" -or $_.Provider -eq $Provider) -and
        ($Environment -eq "All" -or $_.Environment -eq $Environment)
    }
)

# ==========================================================
# 2. Verificacao das ferramentas
# ==========================================================

$SqlCmd = $null
$Psql = $null

if ($Provider -in @("All", "SqlServer")) {
    $SqlCmd = Get-Command sqlcmd `
        -CommandType Application `
        -ErrorAction Stop |
    Select-Object -First 1
}

if ($Provider -in @("All", "PostgreSql")) {
    $Psql = Get-Command psql `
        -CommandType Application `
        -ErrorAction Stop |
    Select-Object -First 1
}

foreach ($Variable in @("SQLCMDPASSWORD", "PGPASSWORD")) {

    if ($null -ne [System.Environment]::GetEnvironmentVariable(
            $Variable, "Process"
        )) {
        throw "Variavel preexistente: $Variable"
    }
}

# ==========================================================
# 3. Consultas de identificacao
# ==========================================================

$SqlServerQuery = @"
SET NOCOUNT ON;

SELECT CONCAT(
    DB_NAME(),
    '|',
    ORIGINAL_LOGIN(),
    '|',
    USER_NAME(), '|',
    UPPER(CONVERT(nvarchar(128), SERVERPROPERTY('MachineName'))),
    '\', UPPER(CONVERT(nvarchar(128), SERVERPROPERTY('InstanceName'))), '|',
    CASE WHEN IS_SRVROLEMEMBER('sysadmin') = 0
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
         THEN '0' ELSE '1' END
);
"@

$PostgreSqlQuery = @"
SELECT
    current_database() || '|' ||
    session_user || '|' ||
    current_user || '|' || CASE WHEN inet_server_addr() IN ('127.0.0.1'::inet, '::1'::inet)
    AND inet_server_port() = 5432
    AND EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = current_user AND rolcanlogin)
    AND NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles r WHERE pg_catalog.pg_has_role(current_user, r.oid, 'MEMBER') AND (r.rolsuper OR r.rolcreaterole OR r.rolcreatedb OR r.rolreplication OR r.rolbypassrls OR r.rolname IN ('pg_read_all_data','pg_write_all_data','pg_read_server_files','pg_write_server_files','pg_execute_server_program','pg_signal_backend','pg_checkpoint','pg_maintain','pg_create_subscription')))
    AND NOT EXISTS (SELECT 1 FROM pg_catalog.pg_database d WHERE d.datname = current_database() AND pg_catalog.pg_has_role(current_user, d.datdba, 'MEMBER')) THEN 'local:5432|0' ELSE 'invalid|1' END;
"@

# ==========================================================
# 4. Execucao dos testes
# ==========================================================

$Results = @()

Write-Host ""
Write-Host "================================================"
Write-Host " DSF BUSINESS - DATABASE CONNECTION TESTS"
Write-Host "================================================"
Write-Host ""

foreach ($Test in $SelectedTests) {

    $Timer = [System.Diagnostics.Stopwatch]::StartNew()

    $EnvironmentName = $Test.Environment.ToLowerInvariant()
    $ProviderName = $Test.Provider.ToLowerInvariant()

    $Database = "dsf_business_$EnvironmentName"

    $Username = "dsf_${EnvironmentName}_$($Test.Profile)"

    $CredentialFile = "$EnvironmentName-$($Test.Profile).xml"

    $CredentialPath = Join-Path `
        (Join-Path $SecretRoot $ProviderName) `
        $CredentialFile

    $Credential = $null
    $Password = $null
    $Variable = $null
    $VariableLoaded = $false

    $Status = "FALHA"
    $Detail = "Teste nao concluido."

    Write-Host "[$($Test.Id)] $($Test.Provider) - $Username"

    try {

        # Protecao contra ambientes indevidos

        if ($Database -notin $AllowedDatabases) {
            throw "Banco nao autorizado para homologacao."
        }

        if (-not (Test-Path -LiteralPath $CredentialPath -PathType Leaf)) {
            throw "Arquivo de credencial nao localizado."
        }

        $GuardRole = if ($Test.Profile -eq 'migrator') {
            'Migrator'
        } else {
            'App'
        }
        if ($Test.Provider -eq "SqlServer") {
            $GuardRole = if ($Test.Profile -eq 'migrator') {
                'Migrator'
            } else {
                'App'
            }
            Assert-DsfExecutionTarget -Provider SqlServer -Environment $Test.Environment `
                -Server $SqlServerInstance -Database $Database -Operation Connection
        } else {
            Assert-DsfExecutionTarget -Provider PostgreSql -Environment $Test.Environment -Server localhost -Port 5432 -Database $Database -Operation Connection
        }

        # Recuperacao DPAPI

        $Credential = Import-Clixml `
            -LiteralPath $CredentialPath

        if ($Credential -isnot [PSCredential]) {
            throw "Formato de credencial invalido."
        }

        if ($Credential.UserName -cne $Username) {
            throw "Identidade da credencial divergente."
        }

        if ($Credential.Password.Length -eq 0) {
            throw "Credencial vazia."
        }

        Assert-DsfCredentialIdentity -Environment $Test.Environment `
            -Role $GuardRole -UserName $Credential.UserName

        $Password = $Credential.GetNetworkCredential().Password

        # Execucao por provedor

        if ($Test.Provider -eq "SqlServer") {

            $Variable = "SQLCMDPASSWORD"

            [System.Environment]::SetEnvironmentVariable(
                $Variable,
                $Password,
                "Process"
            )

            $VariableLoaded = $true
            $Password = $null

            $Output = & $SqlCmd.Source `
                -S $SqlServerInstance `
                -U $Username `
                -d $Database `
                -l 10 `
                -t 15 `
                -b `
                -h -1 `
                -W `
                -w 1024 `
                -Q $SqlServerQuery

            $ExitCode = $LASTEXITCODE
        }
        else {

            $Variable = "PGPASSWORD"

            [System.Environment]::SetEnvironmentVariable(
                $Variable,
                $Password,
                "Process"
            )

            $VariableLoaded = $true
            $Password = $null

            $Output = & $Psql.Source `
                -h $PostgreSqlHost `
                -p $PostgreSqlPort `
                -U $Username `
                -d $Database `
                -w `
                -X `
                -q `
                -t `
                -A `
                -v ON_ERROR_STOP=1 `
                -c $PostgreSqlQuery

            $ExitCode = $LASTEXITCODE
        }

        # Validacao da autenticacao

        if ($ExitCode -ne 0) {
            throw "Falha de conexao. Codigo: $ExitCode"
        }

        $Actual = ($Output -join "`n").Trim()

        $Expected = "$Database|$Username|$Username"

        if ($Test.Provider -eq "SqlServer") {
            $Fields = @($Actual.Split('|'))
            if ($Fields.Count -ne 5 -or $Fields[4] -cnotin @('0', '1')) {
                throw "DSF-GUARD: Invalid SQL Server identity response."
            }
            Assert-DsfConnectedEnvironment -Provider SqlServer -Environment $Test.Environment `
                -Server $SqlServerInstance -Database $Fields[0] -Operation Connection `
                -Role $GuardRole -SessionUser $Fields[1] -CurrentUser $Fields[2] `
                -IsPrivileged ($Fields[4] -ceq '1') -ObservedServer $Fields[3] `
                -ExpectedServerIdentity $ExpectedSqlServer
        }
        else {
            $Fields = @($Actual.Split('|'))
            if ($Fields.Count -ne 5 -or $Fields[4] -cnotin @('0', '1')) {
                throw 'DSF-GUARD: Invalid PostgreSQL identity response.'
            }
            Assert-DsfConnectedEnvironment -Provider PostgreSql -Environment $Test.Environment -Server localhost -Port 5432 -Database $Fields[0] -Operation Connection -Role $GuardRole -SessionUser $Fields[1] -CurrentUser $Fields[2] -IsPrivileged ($Fields[4] -ceq '1') -ObservedServer $Fields[3] -ExpectedServerIdentity 'local:5432'
        }

        $Status = "OK"
        $Detail = "Banco e identidade confirmados."
    }
    catch {

        $Status = "FALHA"
        $Detail = $_.Exception.Message
    }
    finally {

        # Limpeza individual da credencial

        if ($VariableLoaded) {

            [System.Environment]::SetEnvironmentVariable(
                $Variable,
                $null,
                "Process"
            )
        }

        $Password = $null

        if ($Credential -is [PSCredential]) {
            $Credential.Password.Dispose()
        }

        $Credential = $null

        $Timer.Stop()
    }

    $Results += [PSCustomObject]@{
        Id = $Test.Id
        Provedor = $Test.Provider
        Ambiente = $Test.Environment
        Banco = $Database
        Usuario = $Username
        Resultado = $Status
        DuracaoMs = $Timer.ElapsedMilliseconds
        Detalhe = $Detail
    }

    if ($Status -eq "OK") {

        Write-Host "  [OK] $Detail" `
            -ForegroundColor Green
    }
    else {

        Write-Host "  [FALHA] $Detail" `
            -ForegroundColor Red
    }
}

# ==========================================================
# 5. Consolidacao
# ==========================================================

$Approved = @(
    $Results | Where-Object { $_.Resultado -eq "OK" }
).Count

$Failed = @(
    $Results | Where-Object { $_.Resultado -eq "FALHA" }
).Count

$Total = $Results.Count

Write-Host ""
Write-Host "================================================"
Write-Host " RESULTADO CONSOLIDADO"
Write-Host "================================================"

$Results |
Format-Table `
        Id,
Provedor,
Ambiente,
Usuario,
Resultado,
DuracaoMs `
        -AutoSize

Write-Host "Total     : $Total"
Write-Host "Aprovados : $Approved" -ForegroundColor Green
Write-Host "Falhas    : $Failed"

# ==========================================================
# 6. Validacao final das variaveis
# ==========================================================

foreach ($Variable in @("SQLCMDPASSWORD", "PGPASSWORD")) {

    if ($null -ne [System.Environment]::GetEnvironmentVariable(
            $Variable, "Process"
        )) {
        Write-Host "[FALHA] Variavel nao removida: $Variable" `
            -ForegroundColor Red

        exit 1
    }

    Write-Host "[OK] Variavel ausente: $Variable" `
        -ForegroundColor Green
}

if ($Failed -gt 0) {

    Write-Host ""
    Write-Host "Detalhes das falhas:"

    $Results |
    Where-Object { $_.Resultado -eq "FALHA" } |
    Format-List Id, Provedor, Usuario, Detalhe

    exit 1
}

Write-Host ""
Write-Host "TODOS OS TESTES APROVADOS." `
    -ForegroundColor Green

exit 0
