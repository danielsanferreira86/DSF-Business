<#
 DSF BUSINESS STARTER KIT
 Script: Test-DsfPostgreSqlPermissions
 Categoria: Validacao
 Versao: 1.1.0
#>
param(
    [ValidateSet('Dev', 'Test')]
    [string]$Environment = 'Dev'
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') {
    throw 'Windows e DPAPI requeridos.'
}
$Psql = (Get-Command psql -CommandType Application | Select-Object -First 1).Source
$EnvName = $Environment.ToLowerInvariant()
$Database = "dsf_business_$EnvName"
if ($Database -notin @('dsf_business_dev', 'dsf_business_test')) {
    throw 'Banco nao autorizado.'
}
Import-Module -Name (Join-Path $PSScriptRoot '..\common\DsfEnvironmentGuard.psm1') -Force -ErrorAction Stop
foreach ($name in @('PGHOSTADDR', 'PGSERVICE', 'PGOPTIONS')) {
    if (Test-Path "Env:$name") {
        throw "DSF-GUARD: Unexpected connection override: $name"
    }
}
$Environment = if ($EnvName -eq 'dev') {
    'Dev'
} else {
    'Test'
}
Assert-DsfExecutionTarget -Provider PostgreSql -Environment $Environment -Server localhost -Port 5432 -Database $Database -Operation PermissionTest
$SecretRoot = Join-Path $env:LOCALAPPDATA 'DSF\Business\secrets\postgresql'
$AppUser = "dsf_${EnvName}_app"
$Schema = 'dsf_validacao'
$NegativeSchema = 'dsf_validacao_bloqueado'
$Results = [System.Collections.Generic.List[object]]::new()
$Created = $false
$Failed = $false
$CleanupFailed = $false
if ($null -ne [Environment]::GetEnvironmentVariable('PGPASSWORD', 'Process')) {
    throw 'PGPASSWORD preexistente.'
}

function Invoke-DsfPg {
    param([ValidateSet('migrator', 'app')][string]$Profile, [string]$Query)
    $Username = "dsf_${EnvName}_$Profile"
    $Role = if ($Profile -eq 'migrator') {
        'Migrator'
    } else {
        'App'
    }
    Assert-DsfExecutionTarget -Provider PostgreSql -Environment $Environment -Server localhost -Port 5432 -Database $Database -Operation PermissionTest
    $Credential = $null
    $Password = $null
    if ($null -ne [Environment]::GetEnvironmentVariable('PGPASSWORD', 'Process')) {
        throw 'PGPASSWORD preexistente.'
    }
    try {
        $Credential = Import-Clixml -LiteralPath (Join-Path $SecretRoot "$EnvName-$Profile.xml")
        if ($Credential -isnot [PSCredential] -or
            $Credential.UserName -cne $Username -or
            $Credential.Password.Length -eq 0) {
            throw 'Credencial invalida.'
        }
        Assert-DsfCredentialIdentity -Environment $Environment -Role $Role -UserName $Credential.UserName
        $Password = $Credential.GetNetworkCredential().Password
        [Environment]::SetEnvironmentVariable('PGPASSWORD', $Password, 'Process')
        $Password = $null
        $Guard = @'
DO $guard$
BEGIN
    IF current_database() <> '__DB__' OR session_user <> '__USER__' OR current_user <> '__USER__' THEN
        RAISE EXCEPTION 'DSF-GUARD: Banco ou identidade divergente';
    END IF;
    IF (inet_server_addr() IN ('127.0.0.1'::inet, '::1'::inet)
    AND inet_server_port() = 5432
    AND EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = current_user AND rolcanlogin)
    AND NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles r WHERE pg_catalog.pg_has_role(current_user, r.oid, 'MEMBER') AND (r.rolsuper OR r.rolcreaterole OR r.rolcreatedb OR r.rolreplication OR r.rolbypassrls OR r.rolname IN ('pg_read_all_data','pg_write_all_data','pg_read_server_files','pg_write_server_files','pg_execute_server_program','pg_signal_backend','pg_checkpoint','pg_maintain','pg_create_subscription')))
    AND NOT EXISTS (SELECT 1 FROM pg_catalog.pg_database d WHERE d.datname = current_database() AND pg_catalog.pg_has_role(current_user, d.datdba, 'MEMBER'))) IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'DSF-GUARD: Endpoint or privilege mismatch';
    END IF;
END;
$guard$;
'@
        $Guard = $Guard.Replace('__DB__', $Database).Replace('__USER__', $Username)
        $Output = & $Psql -h localhost -p 5432 -U $Username -d $Database -w -X -q -t -A -v ON_ERROR_STOP=1 -c $Guard -c $Query
        $Code = $LASTEXITCODE
        return [PSCustomObject]@{ ExitCode = $Code; Output = ($Output -join "`n").Trim() }
    }
    finally {
        [Environment]::SetEnvironmentVariable('PGPASSWORD', $null, 'Process')
        $Password = $null
        if ($Credential -is [PSCredential]) {
            $Credential.Password.Dispose()
        }
    }
}

function Assert-DsfPg {
    param(
        [string]$Profile,
        [string]$Query,
        [string]$Expected = 'DSF_OK'
    )
    $Result = Invoke-DsfPg -Profile $Profile -Query $Query
    if ($Result.ExitCode -ne 0 -or $Result.Output -cne $Expected) {
        throw "Retorno inesperado: codigo=$($Result.ExitCode); obtido=$($Result.Output); esperado=$Expected"
    }
}

function Invoke-DsfTest {
    param(
        [string]$Id,
        [string]$Profile,
        [string]$Operation,
        [string]$Query,
        [string]$Expected = 'DSF_OK'
    )
    $Timer = [Diagnostics.Stopwatch]::StartNew()
    $Status = 'FALHA'
    $Detail = ''
    try {
        Assert-DsfPg -Profile $Profile -Query $Query -Expected $Expected
        $Status = 'OK'
        $Detail = $Expected
    }
    catch {
        $Detail = $_.Exception.Message
    }
    finally {
        $Timer.Stop()
        $Results.Add([PSCustomObject]@{
            Id = $Id;
            Perfil = $Profile;
            Operacao = $Operation;
            Resultado = $Status;
            DuracaoMs = $Timer.ElapsedMilliseconds;
            Detalhe = $Detail
        })
        $Color = if ($Status -eq 'OK') {
            'Green'
        } else {
            'Red'
        }
        Write-Host "[$Status] $Id - $Operation" -ForegroundColor $Color
    }
    if ($Status -ne 'OK') {
        throw "Teste reprovado: $Id - $Detail"
    }
}

function Invoke-DsfNegative {
    param(
        [string]$Id,
        [string]$Operation,
        [string]$Statement
    )
    # Catch only insufficient_privilege. All other errors fail the test.
    # Explicit rollback also reverses any unexpectedly successful operation.
    $Query = @'
BEGIN;
DO $test$
BEGIN
    EXECUTE '__STATEMENT__';
EXCEPTION WHEN insufficient_privilege THEN
    PERFORM set_config('dsf.validation_result', SQLSTATE, true);
END;
$test$;
SELECT CASE WHEN current_setting('dsf.validation_result', true) = '42501'
    THEN 'DSF_DENIED|42501' ELSE 'DSF_UNEXPECTED_SUCCESS' END;
ROLLBACK;
'@
    $Query = $Query.Replace('__STATEMENT__', $Statement.Replace("'", "''"))
    Invoke-DsfTest -Id $Id -Profile app -Operation $Operation -Query $Query -Expected 'DSF_DENIED|42501'
}

Write-Host "DSF BUSINESS - POSTGRESQL SECURITY TESTS - $Database"
try {
    Invoke-DsfTest TF01 migrator 'Autenticacao Migrator' "SELECT 'DSF_OK';"
    Invoke-DsfTest TF02 app 'Autenticacao App' "SELECT 'DSF_OK';"
    Assert-DsfPg migrator "SELECT CASE WHEN NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname IN ('$Schema','$NegativeSchema')) THEN 'DSF_OK' ELSE 'DSF_SCHEMA_EXISTENTE' END;"

    # Create separately so cleanup ownership is tracked before further tests.
    Assert-DsfPg migrator "CREATE SCHEMA $Schema; SELECT 'DSF_OK';"
    $Created = $true
    Invoke-DsfTest TF03 migrator 'Criar schema' "SELECT CASE WHEN EXISTS (SELECT 1 FROM pg_namespace WHERE nspname='$Schema' AND nspowner=(SELECT oid FROM pg_roles WHERE rolname=current_user)) THEN 'DSF_OK' ELSE 'DSF_FAIL' END;"
    Invoke-DsfTest TF04 migrator 'Criar tabelas' "CREATE TABLE $Schema.teste_permissao (id bigint PRIMARY KEY, descricao varchar(100) NOT NULL, versao bigint NOT NULL DEFAULT 1); CREATE TABLE $Schema.teste_restrito (id bigint PRIMARY KEY, descricao varchar(100) NOT NULL); CREATE TABLE $Schema.teste_ddl (id bigint PRIMARY KEY); SELECT 'DSF_OK';"
    Invoke-DsfTest TF05 migrator 'Inserir registro' "WITH r AS (INSERT INTO $Schema.teste_permissao(id,descricao) VALUES (1,'Migrator') RETURNING id) SELECT CASE WHEN count(*)=1 THEN 'DSF_OK' ELSE 'DSF_FAIL' END FROM r;"
    Invoke-DsfTest TF06 migrator 'Consultar registro' "SELECT CASE WHEN EXISTS (SELECT 1 FROM $Schema.teste_permissao WHERE id=1 AND descricao='Migrator') THEN 'DSF_OK' ELSE 'DSF_FAIL' END;"
    Invoke-DsfTest TF07 migrator 'Atualizar registro' "WITH r AS (UPDATE $Schema.teste_permissao SET descricao='Atualizado',versao=versao+1 WHERE id=1 RETURNING versao) SELECT CASE WHEN count(*)=1 AND min(versao)=2 THEN 'DSF_OK' ELSE 'DSF_FAIL' END FROM r;"
    Invoke-DsfTest TF08 migrator 'Excluir registro' "WITH r AS (DELETE FROM $Schema.teste_permissao WHERE id=1 RETURNING id) SELECT CASE WHEN count(*)=1 THEN 'DSF_OK' ELSE 'DSF_FAIL' END FROM r;"
    Invoke-DsfTest TF09 migrator 'Alterar tabela' "ALTER TABLE $Schema.teste_ddl ADD COLUMN descricao varchar(100); SELECT 'DSF_OK';"
    Invoke-DsfTest TF10 migrator 'Excluir tabela auxiliar' "DROP TABLE $Schema.teste_ddl; SELECT 'DSF_OK';"
    Assert-DsfPg migrator "GRANT USAGE ON SCHEMA $Schema TO $AppUser; GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE $Schema.teste_permissao TO $AppUser; SELECT 'DSF_OK';"
    Invoke-DsfTest TF11 app 'Inserir registro autorizado' "WITH r AS (INSERT INTO $Schema.teste_permissao(id,descricao) VALUES (2,'App') RETURNING id) SELECT CASE WHEN count(*)=1 THEN 'DSF_OK' ELSE 'DSF_FAIL' END FROM r;"
    Invoke-DsfTest TF12 app 'Consultar registro autorizado' "SELECT CASE WHEN EXISTS (SELECT 1 FROM $Schema.teste_permissao WHERE id=2 AND descricao='App') THEN 'DSF_OK' ELSE 'DSF_FAIL' END;"
    Invoke-DsfTest TF13 app 'Atualizar registro autorizado' "WITH r AS (UPDATE $Schema.teste_permissao SET descricao='Atualizado',versao=versao+1 WHERE id=2 RETURNING versao) SELECT CASE WHEN count(*)=1 AND min(versao)=2 THEN 'DSF_OK' ELSE 'DSF_FAIL' END FROM r;"
    Invoke-DsfTest TF14 app 'Excluir registro autorizado' "WITH r AS (DELETE FROM $Schema.teste_permissao WHERE id=2 RETURNING id) SELECT CASE WHEN count(*)=1 THEN 'DSF_OK' ELSE 'DSF_FAIL' END FROM r;"
    Invoke-DsfNegative TF15 'Bloquear CREATE SCHEMA' "CREATE SCHEMA $NegativeSchema"
    Invoke-DsfNegative TF16 'Bloquear CREATE TABLE' "CREATE TABLE $Schema.teste_bloqueado (id bigint)"
    Invoke-DsfNegative TF17 'Bloquear ALTER TABLE' "ALTER TABLE $Schema.teste_permissao ADD COLUMN bloqueado integer"
    Invoke-DsfNegative TF18 'Bloquear DROP TABLE' "DROP TABLE $Schema.teste_permissao"
    Invoke-DsfNegative TF19 'Bloquear SELECT restrito' "SELECT id FROM $Schema.teste_restrito"
    Invoke-DsfNegative TF20 'Bloquear INSERT restrito' "INSERT INTO $Schema.teste_restrito VALUES (1,'Teste')"
}
catch {
    $Failed = $true
    Write-Host "[FALHA] $($_.Exception.Message)" -ForegroundColor Red
}
finally {
    if ($Created) {
        try {
            # No CASCADE: unexpected dependencies must stop cleanup.
            Assert-DsfPg migrator "DROP TABLE IF EXISTS $Schema.teste_ddl, $Schema.teste_restrito, $Schema.teste_permissao; DROP SCHEMA $Schema; SELECT 'DSF_OK';"
            Write-Host '[OK] Objetos removidos.' -ForegroundColor Green
        }
        catch {
            $CleanupFailed = $true;
            Write-Host "[FALHA] Limpeza: $($_.Exception.Message)" -ForegroundColor Red
        }
    }
}
$Approved = @($Results | Where-Object Resultado -eq 'OK').Count
$Rejected = @($Results | Where-Object Resultado -eq 'FALHA').Count
$Results | Format-Table Id, Perfil, Operacao, Resultado, DuracaoMs -AutoSize
Write-Host "Previstos: 20 | Executados: $($Results.Count) | Aprovados: $Approved | Falhas: $Rejected"
if ($Rejected -gt 0) {
    $Results | Where-Object Resultado -eq 'FALHA' | Format-List
}
if ($null -ne [Environment]::GetEnvironmentVariable('PGPASSWORD', 'Process')) {
    Write-Host '[FALHA] PGPASSWORD residual.';
    exit 1
}
Write-Host '[OK] PGPASSWORD ausente.' -ForegroundColor Green
if ($Failed -or
    $CleanupFailed -or
    $Approved -ne 20) {
    exit 1
}
Write-Host 'TODOS OS TESTES APROVADOS.' -ForegroundColor Green
exit 0
