
<#
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script    : Invoke-DsfSqlServerProvisioning
 Categoria : Seguranca
 Descricao : Execucao segura do PV00004 SQL Server
 Autor     : Daniel S Ferreira
 Data      : 2026-12-04
 Versao    : 1.0.0
============================================================
#>

param(
    [string]$ServerInstance = ".\SQLEXPRESS"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ($env:OS -ne "Windows_NT") {
    throw "Este script requer Windows e DPAPI."
}

$SqlCmd = Get-Command sqlcmd -ErrorAction Stop

$RepositoryRoot = (
    Resolve-Path (Join-Path $PSScriptRoot "..\..")
).Path

$ScriptPath = Join-Path $RepositoryRoot `
    "database\sqlserver\provisioning\PV00004.sql"

$SecretRoot = Join-Path $env:LOCALAPPDATA `
    "DSF\Business\secrets\sqlserver"

if (-not (Test-Path -LiteralPath $ScriptPath -PathType Leaf)) {
    throw "Script PV00004 nao localizado."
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

foreach ($Item in $Credentials) {

    $FilePath = Join-Path $SecretRoot $Item.File

    if (-not (Test-Path -LiteralPath $FilePath -PathType Leaf)) {
        throw "Credencial ausente: $($Item.File)"
    }

    if ($null -ne [Environment]::GetEnvironmentVariable(
            $Item.Variable, "Process"
        )) {
        throw "Variavel preexistente: $($Item.Variable)"
    }
}

$LoadedVariables = @()

try {

    # 2. Recuperacao das credenciais

    foreach ($Item in $Credentials) {

        $FilePath = Join-Path $SecretRoot $Item.File

        $Credential = Import-Clixml `
            -LiteralPath $FilePath

        if ($Credential -isnot [PSCredential]) {
            throw "Formato de credencial invalido."
        }

        try {

            if ($Credential.UserName -ne $Item.Username) {
                throw "Identidade divergente: $($Item.File)"
            }

            $Password = $Credential.GetNetworkCredential().Password

            if (
                $Password -cnotmatch '^[A-Za-z0-9!@#%_+=.\-]{32}$' -or
                $Password -cnotmatch '[A-Z]' -or
                $Password -cnotmatch '[a-z]' -or
                $Password -notmatch '[0-9]' -or
                $Password -notmatch '[!@#%_+=.\-]'
            ) {
                throw "Credencial fora do padrao DSF."
            }

            [Environment]::SetEnvironmentVariable(
                $Item.Variable,
                $Password,
                "Process"
            )

            $LoadedVariables += $Item.Variable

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

    # 3. Execucao do provisionamento

    Write-Host ""
    Write-Host "Executando PV00004 SQL Server..."
    Write-Host "Instancia: $ServerInstance"
    Write-Host ""

    & $SqlCmd.Source `
        -S $ServerInstance `
        -E `
        -d master `
        -b `
        -i $ScriptPath

    $ExitCode = $LASTEXITCODE

    if ($ExitCode -ne 0) {
        throw "PV00004 falhou. Codigo: $ExitCode"
    }

    Write-Host ""
    Write-Host "[OK] PV00004 executado." `
        -ForegroundColor Green
}
finally {

    # 4. Remocao das variaveis temporarias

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
