
<#
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script    : Set-DsfPostgreSqlAdminCredential
 Categoria : Seguranca
 Descricao : Cadastro da credencial administrativa PostgreSQL
 Autor     : Daniel S Ferreira
 Data      : 2026-12-04
 Versao    : 1.0.0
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

$SecretRoot = Join-Path $env:LOCALAPPDATA `
    "DSF\Business\secrets\postgresql"

$FilePath = Join-Path $SecretRoot "admin.xml"

New-Item -ItemType Directory `
    -Path $SecretRoot -Force | Out-Null

if (Test-Path -LiteralPath $FilePath) {

    Write-Host "Ja existe uma credencial administrativa." `
        -ForegroundColor Yellow

    $Confirmation = Read-Host "Deseja substituir? (S/N)"

    if ($Confirmation -ne "S") {
        Write-Host "Credencial existente preservada."
        return
    }
}

if ($null -ne [Environment]::GetEnvironmentVariable(
        "PGPASSWORD", "Process"
    )) {
    throw "PGPASSWORD ja esta definida neste processo."
}

$SecurePassword = Read-Host `
    "Informe a senha administrativa do PostgreSQL" `
    -AsSecureString

$TempFile = Join-Path $SecretRoot `
    ("admin-" + [Guid]::NewGuid().ToString("N") + ".tmp")

try {

    if ($SecurePassword.Length -eq 0) {
        throw "A senha nao pode ser vazia."
    }

    $Credential = [PSCredential]::new(
        $AdminUser,
        $SecurePassword
    )

    $Password = $Credential.GetNetworkCredential().Password

    [Environment]::SetEnvironmentVariable(
        "PGPASSWORD",
        $Password,
        "Process"
    )

    $Password = $null

    Write-Host ""
    Write-Host "Validando autenticacao administrativa..."

    $Query = @"
SELECT CASE
    WHEN rolsuper THEN 'OK'
    ELSE 'DENIED'
END
FROM pg_roles
WHERE rolname = current_user;
"@

    $Result = & $Psql.Source `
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
        -c $Query

    $ExitCode = $LASTEXITCODE

    if (
        $ExitCode -ne 0 -or
        (($Result -join "").Trim() -ne "OK")
    ) {
        throw "Falha na autenticacao administrativa."
    }

    Write-Host "[OK] Autenticacao validada." `
        -ForegroundColor Green

    $Credential | Export-Clixml `
        -LiteralPath $TempFile

    if (Test-Path -LiteralPath $FilePath) {
        [System.IO.File]::Replace(
            $TempFile,
            $FilePath,
            $null
        )
    }
    else {
        [System.IO.File]::Move(
            $TempFile,
            $FilePath
        )
    }

    Write-Host "[OK] Credencial armazenada via DPAPI." `
        -ForegroundColor Green

    Write-Host "Arquivo: $FilePath"
}
finally {

    [Environment]::SetEnvironmentVariable(
        "PGPASSWORD",
        $null,
        "Process"
    )

    $Password = $null
    $Credential = $null
    $SecurePassword.Dispose()

    if (Test-Path -LiteralPath $TempFile) {
        Remove-Item -LiteralPath $TempFile -Force
    }

    Write-Host "Variavel temporaria removida." `
        -ForegroundColor Green
}
