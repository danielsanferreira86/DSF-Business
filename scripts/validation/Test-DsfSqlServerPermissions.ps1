
<#
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script    : Test-DsfSqlServerPermissions
 Categoria : Validacao
 Descricao : Testes funcionais de seguranca SQL Server
 Autor     : Daniel S Ferreira
 Data      : 2026-12-04
 Versao    : 1.1.0
============================================================
#>

param(
    [ValidateSet("Dev", "Test")]
    [string]$Environment = "Dev"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ==========================================================
# 1. Configuracoes
# ==========================================================

if ($env:OS -ne "Windows_NT") {
    throw "Este script requer Windows e DPAPI."
}

$SqlCmd = Get-Command sqlcmd `
    -CommandType Application `
    -ErrorAction Stop |
Select-Object -First 1

$Instance = ".\SQLEXPRESS"
$EnvironmentName = $Environment.ToLowerInvariant()
$Database = "dsf_business_$EnvironmentName"

$AllowedDatabases = @(
    "dsf_business_dev",
    "dsf_business_test"
)

if ($Database -notin $AllowedDatabases) {
    throw "Banco nao autorizado para homologacao."
}

$GuardPath = Join-Path $PSScriptRoot "..\common\DsfEnvironmentGuard.psm1"
Import-Module -Name $GuardPath -Force -ErrorAction Stop
Assert-DsfExecutionTarget -Provider SqlServer -Environment $Environment `
    -Server $Instance -Database $Database -Operation PermissionTest

$ExpectedMachine = [System.Environment]::MachineName.ToUpperInvariant()
if ($ExpectedMachine -notmatch '^[A-Z0-9_-]+$') {
    throw "DSF-GUARD: Invalid local machine identity."
}

# Same-session checks, including NULL rejection. No output on success.
$TargetGuard = @"
SET NOCOUNT ON;
IF ISNULL(DB_NAME(), N'') COLLATE Latin1_General_100_BIN2 <> N'$Database'
    THROW 51100, 'DSF-GUARD: Database mismatch.', 1;
IF ISNULL(UPPER(CONVERT(nvarchar(128), SERVERPROPERTY('MachineName'))), N'') COLLATE Latin1_General_100_BIN2 <> N'$ExpectedMachine'
    OR ISNULL(UPPER(CONVERT(nvarchar(128), SERVERPROPERTY('InstanceName'))), N'') COLLATE Latin1_General_100_BIN2 <> N'SQLEXPRESS'
    THROW 51101, 'DSF-GUARD: Server mismatch.', 1;
"@

$SecretRoot = Join-Path $env:LOCALAPPDATA `
    "DSF\Business\secrets\sqlserver"

$MigratorUser = "dsf_${EnvironmentName}_migrator"
$AppUser = "dsf_${EnvironmentName}_app"

$Schema = "dsf_validacao"
$NegativeSchema = "dsf_validacao_bloqueado"

$Results = [System.Collections.Generic.List[object]]::new()

$SchemaCreated = $false
$CleanupFailed = $false
$ExecutionFailed = $false

if ($null -ne [System.Environment]::GetEnvironmentVariable(
        "SQLCMDPASSWORD", "Process"
    )) {
    throw "SQLCMDPASSWORD ja esta definida."
}

# ==========================================================
# 2. Executor SQL autenticado
# ==========================================================

function Invoke-DsfSql {

    param(
        [ValidateSet("migrator", "app")]
        [string]$Profile,

        [Parameter(Mandatory)]
        [string]$Query
    )

    Assert-DsfExecutionTarget -Provider SqlServer -Environment $Environment `
        -Server $Instance -Database $Database -Operation PermissionTest
    $GuardRole = if ($Profile -eq 'migrator') {
        'Migrator'
    } else {
        'App'
    }
    $Username = "dsf_${EnvironmentName}_${Profile}"

    $CredentialPath = Join-Path $SecretRoot `
        "$EnvironmentName-$Profile.xml"

    $Credential = $null
    $Password = $null

    if ($null -ne [System.Environment]::GetEnvironmentVariable(
            "SQLCMDPASSWORD", "Process"
        )) {
        throw "SQLCMDPASSWORD ja esta definida."
    }

    try {

        $Credential = Import-Clixml `
            -LiteralPath $CredentialPath

        if ($Credential -isnot [PSCredential]) {
            throw "Credencial invalida."
        }

        if ($Credential.UserName -cne $Username) {
            throw "Identidade divergente."
        }

        Assert-DsfCredentialIdentity -Environment $Environment `
            -Role $GuardRole -UserName $Credential.UserName

        if ($Credential.Password.Length -eq 0) {
            throw "Credencial vazia."
        }

        $Password = $Credential.GetNetworkCredential().Password

        [System.Environment]::SetEnvironmentVariable(
            "SQLCMDPASSWORD",
            $Password,
            "Process"
        )

        $Password = $null

        $IdentityGuard = @"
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

        # Execute the payload only after the guard, in the same session.
        # Dynamic SQL prevents payload compilation before the guard runs.
        $EscapedQuery = $Query.Replace("'", "''")
        $FullQuery = $TargetGuard + "`n" + $IdentityGuard + "`nEXEC sys.sp_executesql N'$EscapedQuery';"

        $Output = & $SqlCmd.Source `
            -S $Instance `
            -U $Username `
            -d $Database `
            -l 10 `
            -t 15 `
            -b `
            -x `
            -h -1 `
            -W `
            -w 200 `
            -Q $FullQuery

        $ExitCode = $LASTEXITCODE

        return [PSCustomObject]@{
            ExitCode = $ExitCode
            Output = ($Output -join "`n").Trim()
        }
    }
    finally {

        [System.Environment]::SetEnvironmentVariable(
            "SQLCMDPASSWORD",
            $null,
            "Process"
        )

        $Password = $null

        if ($Credential -is [PSCredential]) {
            $Credential.Password.Dispose()
        }

        $Credential = $null
    }
}

# ==========================================================
# 3. Registro dos resultados
# ==========================================================

function Add-DsfResult {

    param(
        [string]$Id,
        [string]$Profile,
        [string]$Operation,
        [string]$Expected,
        [string]$Actual,
        [bool]$Approved,
        [long]$Duration
    )

    $Status = if ($Approved) {
        "OK"
    } else {
        "FALHA"
    }

    $Results.Add([PSCustomObject]@{
            Id = $Id
            Perfil = $Profile
            Operacao = $Operation
            Esperado = $Expected
            Obtido = $Actual
            Resultado = $Status
            DuracaoMs = $Duration
        })

    $Color = if ($Approved) {
        "Green"
    } else {
        "Red"
    }

    Write-Host "[$Status] $Id - $Operation" `
        -ForegroundColor $Color
}

# ==========================================================
# 4. Testes positivos
# ==========================================================

function Invoke-DsfPositiveTest {

    param(
        [string]$Id,
        [string]$Profile,
        [string]$Operation,
        [string]$Query
    )

    $Timer = [System.Diagnostics.Stopwatch]::StartNew()

    try {

        $Result = Invoke-DsfSql `
            -Profile $Profile `
            -Query $Query

        $Approved = (
            $Result.ExitCode -eq 0 -and
            $Result.Output -ceq "DSF_OK"
        )

        Add-DsfResult `
            -Id $Id `
            -Profile $Profile `
            -Operation $Operation `
            -Expected "PERMITIDO" `
            -Actual $Result.Output `
            -Approved $Approved `
            -Duration $Timer.ElapsedMilliseconds

        if (-not $Approved) {
            throw "Teste positivo reprovado: $Id"
        }
    }
    finally {
        $Timer.Stop()
    }
}

# ==========================================================
# 5. Testes negativos
# ==========================================================

function Invoke-DsfNegativeTest {

    param(
        [string]$Id,
        [string]$Operation,
        [string]$Statement,
        [int[]]$AllowedErrors
    )

    $Timer = [System.Diagnostics.Stopwatch]::StartNew()

    try {

        $SafeStatement = $Statement.Replace("'", "''")

        $Query = @"
SET XACT_ABORT OFF;

BEGIN TRANSACTION;

BEGIN TRY

    EXEC sys.sp_executesql N'$SafeStatement';

    ROLLBACK TRANSACTION;

    SELECT 'DSF_UNEXPECTED_SUCCESS';

END TRY
BEGIN CATCH

    DECLARE @erro INT = ERROR_NUMBER();

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    SELECT CONCAT('DSF_DENIED|', @erro);

END CATCH;
"@

        $Result = Invoke-DsfSql `
            -Profile "app" `
            -Query $Query

        $Approved = $false

        if (
            $Result.ExitCode -eq 0 -and
            $Result.Output -match '^DSF_DENIED\|(\d+)$'
        ) {

            $ErrorNumber = [int]$Matches[1]

            $Approved = $ErrorNumber -in $AllowedErrors
        }

        Add-DsfResult `
            -Id $Id `
            -Profile "app" `
            -Operation $Operation `
            -Expected ($AllowedErrors -join ",") `
            -Actual $Result.Output `
            -Approved $Approved `
            -Duration $Timer.ElapsedMilliseconds

        if (-not $Approved) {
            throw "Teste negativo reprovado: $Id"
        }
    }
    finally {
        $Timer.Stop()
    }
}

# ==========================================================
# 6. Execucao da suite
# ==========================================================

Write-Host ""
Write-Host "================================================"
Write-Host " DSF BUSINESS - SQL SERVER SECURITY TESTS"
Write-Host "================================================"
Write-Host "Banco: $Database"
Write-Host ""

try {

    # TF01 - Autenticacao Migrator

    Invoke-DsfPositiveTest `
        -Id "TF01" `
        -Profile "migrator" `
        -Operation "Autenticacao Migrator" `
        -Query "SELECT 'DSF_OK';"

    # TF02 - Autenticacao App

    Invoke-DsfPositiveTest `
        -Id "TF02" `
        -Profile "app" `
        -Operation "Autenticacao App" `
        -Query "SELECT 'DSF_OK';"

    # Pre-validacao dos objetos como administrador

    Assert-DsfExecutionTarget -Provider SqlServer -Environment $Environment `
        -Server $Instance -Database $Database -Operation Diagnostic

    $PreflightQuery = $TargetGuard + "`n" + @"
IF ISNULL(IS_SRVROLEMEMBER('sysadmin'), 0) <> 1
    THROW 51104, 'DSF-GUARD: Preflight requires local administrator.', 1;

IF SCHEMA_ID(N'$Schema') IS NOT NULL
    THROW 51004, 'Schema de validacao preexistente.', 1;

IF SCHEMA_ID(N'$NegativeSchema') IS NOT NULL
    THROW 51005, 'Schema de teste negativo preexistente.', 1;

SELECT 'DSF_OK';
"@

    $Preflight = & $SqlCmd.Source `
        -S $Instance `
        -E `
        -d $Database `
        -b `
        -x `
        -l 10 `
        -t 15 `
        -h -1 `
        -W `
        -Q $PreflightQuery

    if (
        $LASTEXITCODE -ne 0 -or
        (($Preflight -join "`n").Trim() -cne "DSF_OK")
    ) {
        throw "Falha na pre-validacao dos schemas."
    }

    # TF03 - Criacao do schema

    Invoke-DsfPositiveTest `
        -Id "TF03" `
        -Profile "migrator" `
        -Operation "Criar schema" `
        -Query @"
EXEC(N'CREATE SCHEMA [$Schema] AUTHORIZATION [$MigratorUser]');
SELECT 'DSF_OK';
"@

    $SchemaCreated = $true

    # TF04 - Criacao das tabelas

    Invoke-DsfPositiveTest `
        -Id "TF04" `
        -Profile "migrator" `
        -Operation "Criar tabelas" `
        -Query @"
CREATE TABLE [$Schema].[teste_permissao] (
    id BIGINT NOT NULL PRIMARY KEY,
    descricao NVARCHAR(100) NOT NULL,
    versao BIGINT NOT NULL DEFAULT 1
);

CREATE TABLE [$Schema].[teste_restrito] (
    id BIGINT NOT NULL PRIMARY KEY,
    descricao NVARCHAR(100) NOT NULL
);

CREATE TABLE [$Schema].[teste_ddl] (
    id BIGINT NOT NULL PRIMARY KEY
);

SELECT 'DSF_OK';
"@

    # TF05 - INSERT Migrator

    Invoke-DsfPositiveTest `
        -Id "TF05" `
        -Profile "migrator" `
        -Operation "Inserir registro" `
        -Query @"
INSERT INTO [$Schema].[teste_permissao]
    (id, descricao)
VALUES (1, N'Migrator');

IF @@ROWCOUNT <> 1
    THROW 51010, 'INSERT divergente.', 1;

SELECT 'DSF_OK';
"@

    # TF06 - SELECT Migrator

    Invoke-DsfPositiveTest `
        -Id "TF06" `
        -Profile "migrator" `
        -Operation "Consultar registro" `
        -Query @"
IF NOT EXISTS (
    SELECT 1
    FROM [$Schema].[teste_permissao]
    WHERE id = 1 AND descricao = N'Migrator'
)
    THROW 51011, 'Registro nao localizado.', 1;

SELECT 'DSF_OK';
"@

    # TF07 - UPDATE Migrator

    Invoke-DsfPositiveTest `
        -Id "TF07" `
        -Profile "migrator" `
        -Operation "Atualizar registro" `
        -Query @"
UPDATE [$Schema].[teste_permissao]
SET descricao = N'Migrator atualizado',
    versao = versao + 1
WHERE id = 1;

IF @@ROWCOUNT <> 1
    THROW 51012, 'UPDATE divergente.', 1;

SELECT 'DSF_OK';
"@

    # TF08 - DELETE Migrator

    Invoke-DsfPositiveTest `
        -Id "TF08" `
        -Profile "migrator" `
        -Operation "Excluir registro" `
        -Query @"
DELETE FROM [$Schema].[teste_permissao]
WHERE id = 1;

IF @@ROWCOUNT <> 1
    THROW 51013, 'DELETE divergente.', 1;

SELECT 'DSF_OK';
"@

    # TF09 - ALTER TABLE Migrator

    Invoke-DsfPositiveTest `
        -Id "TF09" `
        -Profile "migrator" `
        -Operation "Alterar tabela" `
        -Query @"
ALTER TABLE [$Schema].[teste_ddl]
ADD descricao NVARCHAR(100) NULL;

SELECT 'DSF_OK';
"@

    # TF10 - DROP TABLE Migrator

    Invoke-DsfPositiveTest `
        -Id "TF10" `
        -Profile "migrator" `
        -Operation "Excluir tabela auxiliar" `
        -Query @"
DROP TABLE [$Schema].[teste_ddl];

SELECT 'DSF_OK';
"@

    # Concessao temporaria de DML
    # Somente na tabela autorizada

    $Grant = Invoke-DsfSql `
        -Profile "migrator" `
        -Query @"
GRANT SELECT, INSERT, UPDATE, DELETE
ON OBJECT::[$Schema].[teste_permissao]
TO [$AppUser];

SELECT 'DSF_OK';
"@

    if (
        $Grant.ExitCode -ne 0 -or
        $Grant.Output -cne "DSF_OK"
    ) {
        throw "Falha na concessao temporaria de DML."
    }

    # TF11 - INSERT App

    Invoke-DsfPositiveTest `
        -Id "TF11" `
        -Profile "app" `
        -Operation "Inserir registro autorizado" `
        -Query @"
INSERT INTO [$Schema].[teste_permissao]
    (id, descricao)
VALUES (2, N'Aplicacao');

IF @@ROWCOUNT <> 1
    THROW 51020, 'INSERT divergente.', 1;

SELECT 'DSF_OK';
"@

    # TF12 - SELECT App

    Invoke-DsfPositiveTest `
        -Id "TF12" `
        -Profile "app" `
        -Operation "Consultar registro autorizado" `
        -Query @"
IF NOT EXISTS (
    SELECT 1
    FROM [$Schema].[teste_permissao]
    WHERE id = 2 AND descricao = N'Aplicacao'
)
    THROW 51021, 'Registro nao localizado.', 1;

SELECT 'DSF_OK';
"@

    # TF13 - UPDATE App

    Invoke-DsfPositiveTest `
        -Id "TF13" `
        -Profile "app" `
        -Operation "Atualizar registro autorizado" `
        -Query @"
UPDATE [$Schema].[teste_permissao]
SET descricao = N'Aplicacao atualizada',
    versao = versao + 1
WHERE id = 2;

IF @@ROWCOUNT <> 1
    THROW 51022, 'UPDATE divergente.', 1;

SELECT 'DSF_OK';
"@

    # TF14 - DELETE App

    Invoke-DsfPositiveTest `
        -Id "TF14" `
        -Profile "app" `
        -Operation "Excluir registro autorizado" `
        -Query @"
DELETE FROM [$Schema].[teste_permissao]
WHERE id = 2;

IF @@ROWCOUNT <> 1
    THROW 51023, 'DELETE divergente.', 1;

SELECT 'DSF_OK';
"@

    # TF15 - CREATE SCHEMA bloqueado

    $StatementTF15 = (
        "IF HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'CREATE SCHEMA') = 0",
        "BEGIN",
        "    EXEC(N'CREATE SCHEMA [$NegativeSchema];');",
        "END",
        "ELSE",
        "BEGIN",
        "    THROW 51025, 'Permissao CREATE SCHEMA indevida.', 1;",
        "END;"
    ) -join "`n"

    Invoke-DsfNegativeTest `
        -Id "TF15" `
        -Operation "Bloquear CREATE SCHEMA" `
        -Statement $StatementTF15 `
        -AllowedErrors @(262, 2759)

    # TF16 - CREATE TABLE bloqueado

    Invoke-DsfNegativeTest `
        -Id "TF16" `
        -Operation "Bloquear CREATE TABLE" `
        -Statement "CREATE TABLE [$Schema].[teste_bloqueado] (id BIGINT);" `
        -AllowedErrors @(262)

    # TF17 - ALTER TABLE bloqueado

    $StatementTF17 = (
        "IF HAS_PERMS_BY_NAME(N'[$Schema].[teste_permissao]', 'OBJECT', 'ALTER') = 0",
        "BEGIN",
        "    ALTER TABLE [$Schema].[teste_permissao] ADD bloqueado INT;",
        "END",
        "ELSE",
        "BEGIN",
        "    THROW 51026, 'Permissao ALTER indevida.', 1;",
        "END;"
    ) -join "`n"

    Invoke-DsfNegativeTest `
        -Id "TF17" `
        -Operation "Bloquear ALTER TABLE" `
        -Statement $StatementTF17 `
        -AllowedErrors @(229, 4902, 15151, 1088)

    # TF18 - DROP TABLE bloqueado

    Invoke-DsfNegativeTest `
        -Id "TF18" `
        -Operation "Bloquear DROP TABLE" `
        -Statement "DROP TABLE [$Schema].[teste_permissao];" `
        -AllowedErrors @(229, 3701)

    # TF19 - SELECT restrito

    Invoke-DsfNegativeTest `
        -Id "TF19" `
        -Operation "Bloquear SELECT restrito" `
        -Statement "SELECT id FROM [$Schema].[teste_restrito];" `
        -AllowedErrors @(229)

    # TF20 - INSERT restrito

    Invoke-DsfNegativeTest `
        -Id "TF20" `
        -Operation "Bloquear INSERT restrito" `
        -Statement "INSERT INTO [$Schema].[teste_restrito] VALUES (1, N'Teste');" `
        -AllowedErrors @(229)
}
catch {

    $ExecutionFailed = $true

    Write-Host ""
    Write-Host "[FALHA] $($_.Exception.Message)" `
        -ForegroundColor Red
}
finally {

    # ======================================================
    # 7. Limpeza controlada
    # ======================================================

    if ($SchemaCreated) {

        Write-Host ""
        Write-Host "Removendo objetos de homologacao..."

        try {

            $Cleanup = Invoke-DsfSql `
                -Profile "migrator" `
                -Query @"
DROP TABLE IF EXISTS [$Schema].[teste_ddl];
DROP TABLE IF EXISTS [$Schema].[teste_restrito];
DROP TABLE IF EXISTS [$Schema].[teste_permissao];

DROP SCHEMA [$Schema];

SELECT 'DSF_OK';
"@

            if (
                $Cleanup.ExitCode -ne 0 -or
                $Cleanup.Output -cne "DSF_OK"
            ) {
                throw "Limpeza nao concluida."
            }

            Write-Host "[OK] Objetos removidos." `
                -ForegroundColor Green
        }
        catch {

            $CleanupFailed = $true

            Write-Host "[FALHA] Limpeza dos objetos." `
                -ForegroundColor Red
        }
    }
}

# ==========================================================
# 8. Consolidacao
# ==========================================================

$Approved = @(
    $Results | Where-Object { $_.Resultado -eq "OK" }
).Count

$Failed = @(
    $Results | Where-Object { $_.Resultado -eq "FALHA" }
).Count

Write-Host ""
Write-Host "================================================"
Write-Host " RESULTADO CONSOLIDADO"
Write-Host "================================================"

$Results |
Format-Table `
        Id,
Perfil,
Operacao,
Resultado,
DuracaoMs `
        -AutoSize

Write-Host "Previstos  : 20"
Write-Host "Executados : $($Results.Count)"
Write-Host "Aprovados  : $Approved"
Write-Host "Falhas     : $Failed"

if ($Failed -gt 0) {

    $Results |
    Where-Object { $_.Resultado -eq "FALHA" } |
    Format-List
}

if ($null -ne [System.Environment]::GetEnvironmentVariable(
        "SQLCMDPASSWORD", "Process"
    )) {
    Write-Host "[FALHA] Variavel nao removida." `
        -ForegroundColor Red

    exit 1
}

Write-Host "[OK] Variavel SQLCMDPASSWORD ausente." `
    -ForegroundColor Green

if (
    $ExecutionFailed -or
    $CleanupFailed -or
    $Failed -gt 0 -or
    $Approved -ne 20
) {
    exit 1
}

Write-Host ""
Write-Host "TODOS OS TESTES APROVADOS." `
    -ForegroundColor Green

exit 0
