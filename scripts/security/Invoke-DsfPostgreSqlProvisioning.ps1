
<#
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script    : Invoke-DsfPostgreSqlProvisioning
 Categoria : Seguranca
 Descricao : Execucao automatizada do PV00004 PostgreSQL
 Autor     : Daniel S Ferreira
 Data      : 2026-12-04
 Versao    : 1.1.0
============================================================
#>

param(
    [string]$ServerHost = "localhost",
    [int]$Port = 5432,
    [string]$AdminUser = "postgres"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ($env:OS -ne "Windows_NT") {
    throw "Este script requer Windows e DPAPI."
}

$Psql = Get-Command psql -ErrorAction Stop

$RepositoryRoot = (
    Resolve-Path (Join-Path $PSScriptRoot "..\..")
).Path

$ScriptPath = Join-Path $RepositoryRoot `
    "database\postgresql\provisioning\PV00004.sql"

$SecretRoot = Join-Path $env:LOCALAPPDATA `
    "DSF\Business\secrets\postgresql"

$AdminFilePath = Join-Path $SecretRoot "admin.xml"

if (-not (Test-Path -LiteralPath $ScriptPath -PathType Leaf)) {
    throw "Script PV00004 nao localizado."
}

if (-not (Test-Path -LiteralPath $AdminFilePath -PathType Leaf)) {
    throw "Credencial administrativa nao localizada."
}

$Credentials = @(
    @{
        File = "dev-migrator.xml"
        Username = "dsf_dev_migrator"
        Variable = "DSF_DEV_MIGRATOR_PASSWORD"
    },
    @{
        File = "dev-app.xml"
        Username = "dsf_dev_app"
        Variable = "DSF_DEV_APP_PASSWORD"
    },
    @{
        File = "test-migrator.xml"
        Username = "dsf_test_migrator"
        Variable = "DSF_TEST_MIGRATOR_PASSWORD"
    },
    @{
        File = "test-app.xml"
        Username = "dsf_test_app"
        Variable = "DSF_TEST_APP_PASSWORD"
    }
)

# 1. Verificacao previa

$RequiredVariables = @("PGPASSWORD")

foreach ($Item in $Credentials) {

    $FilePath = Join-Path $SecretRoot $Item.File

    if (-not (Test-Path -LiteralPath $FilePath -PathType Leaf)) {
        throw "Credencial ausente: $($Item.File)"
    }

    $RequiredVariables += $Item.Variable
}

foreach ($Variable in $RequiredVariables) {

    if ($null -ne [Environment]::GetEnvironmentVariable(
            $Variable, "Process"
        )) {
        throw "Variavel preexistente: $Variable"
    }
}

$LoadedVariables = @()

try {

    # 2. Recuperacao da credencial administrativa

    $AdminCredential = Import-Clixml `
        -LiteralPath $AdminFilePath

    if ($AdminCredential -isnot [PSCredential]) {
        throw "Credencial administrativa invalida."
    }

    try {

        if ($AdminCredential.UserName -cne $AdminUser) {
            throw "Usuario administrativo divergente."
        }

        if ($AdminCredential.Password.Length -eq 0) {
            throw "Senha administrativa vazia."
        }

        $AdminPassword = `
            $AdminCredential.GetNetworkCredential().Password

        $LoadedVariables += "PGPASSWORD"

        [Environment]::SetEnvironmentVariable(
            "PGPASSWORD",
            $AdminPassword,
            "Process"
        )

        Write-Host `
            "[OK] Credencial administrativa carregada." `
            -ForegroundColor Green
    }
    finally {

        $AdminPassword = $null
        $AdminCredential.Password.Dispose()
        $AdminCredential = $null
    }

    # 3. Validacao da conexao administrativa

    $AdminQuery = @"
SELECT CASE
    WHEN rolsuper THEN 'OK'
    ELSE 'DENIED'
END
FROM pg_roles
WHERE rolname = current_user;
"@

    $AdminResult = & $Psql.Source `
        -h $ServerHost `
        -p $Port `
        -U $AdminUser `
        -d postgres `
        -w `
        -X `
        -q `
        -t `
        -A `
        -v ON_ERROR_STOP=1 `
        -c $AdminQuery

    $AdminExitCode = $LASTEXITCODE

    if (
        $AdminExitCode -ne 0 -or
        (($AdminResult -join "").Trim() -ne "OK")
    ) {
        throw "Falha na autenticacao administrativa."
    }

    Write-Host `
        "[OK] Autenticacao administrativa validada." `
        -ForegroundColor Green

    # 4. Recuperacao das credenciais tecnicas

    foreach ($Item in $Credentials) {

        $FilePath = Join-Path $SecretRoot $Item.File

        $Credential = Import-Clixml `
            -LiteralPath $FilePath

        if ($Credential -isnot [PSCredential]) {
            throw "Formato de credencial invalido."
        }

        try {

            if ($Credential.UserName -cne $Item.Username) {
                throw "Identidade divergente: $($Item.File)"
            }

            $Password = `
                $Credential.GetNetworkCredential().Password

            if (
                $Password -cnotmatch '^[A-Za-z0-9!@#%_+=.\-]{32}$' -or
                $Password -cnotmatch '[A-Z]' -or
                $Password -cnotmatch '[a-z]' -or
                $Password -notmatch '[0-9]' -or
                $Password -notmatch '[!@#%_+=.\-]'
            ) {
                throw "Credencial fora do padrao DSF."
            }

            $LoadedVariables += $Item.Variable

            [Environment]::SetEnvironmentVariable(
                $Item.Variable,
                $Password,
                "Process"
            )

            Write-Host `
                "[OK] Credencial carregada: $($Item.Username)" `
                -ForegroundColor Green
        }
        finally {

            $Password = $null
            $Credential.Password.Dispose()
            $Credential = $null
        }
    }

    # 5. Execucao do provisionamento

    Write-Host ""
    Write-Host "Executando PV00004 PostgreSQL..."
    Write-Host "Servidor: ${ServerHost}:${Port}"
    Write-Host "Autenticacao: automatizada via DPAPI"
    Write-Host ""

    & $Psql.Source `
        -h $ServerHost `
        -p $Port `
        -U $AdminUser `
        -d postgres `
        -w `
        -X `
        -v ON_ERROR_STOP=1 `
        -f $ScriptPath

    $ExitCode = $LASTEXITCODE

    if ($ExitCode -ne 0) {
        throw "PV00004 falhou. Codigo: $ExitCode"
    }

    Write-Host ""
    Write-Host "[OK] PV00004 executado." `
        -ForegroundColor Green
}
finally {

    # 6. Remocao das variaveis temporarias

    foreach ($Variable in $LoadedVariables) {

        [Environment]::SetEnvironmentVariable(
            $Variable,
            $null,
            "Process"
        )
    }

    Write-Host ""
    Write-Host "Variaveis temporarias removidas." `
        -ForegroundColor Green
}
