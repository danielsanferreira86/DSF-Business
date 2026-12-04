
<#
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script    : New-DsfDatabaseCredentials
 Categoria : Seguranca
 Descricao : Geracao segura de credenciais tecnicas
 Autor     : Daniel S Ferreira
 Data      : 2026-12-04
 Versao    : 1.0.0
============================================================
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ($env:OS -ne "Windows_NT") {
    throw "Este script requer Windows e DPAPI."
}

$SecretRoot = Join-Path `
    $env:LOCALAPPDATA "DSF\Business\secrets"

$Providers = @("sqlserver", "postgresql")
$Environments = @("dev", "test")
$Responsibilities = @("migrator", "app")

$PasswordLength = 32

$Rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()

function Get-DsfRandomIndex {
    param(
        [Parameter(Mandatory)]
        [ValidateRange(1, 256)]
        [int]$Maximum
    )

    $Bytes = New-Object byte[] 1
    $Limit = 256 - (256 % $Maximum)

    do {
        $Rng.GetBytes($Bytes)
        $Value = [int]$Bytes[0]
    } while ($Value -ge $Limit)

    return ($Value % $Maximum)
}

function New-DsfSecurePassword {

    $Upper = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    $Lower = "abcdefghijklmnopqrstuvwxyz"
    $Numbers = "0123456789"
    $Special = "!@#%_-+=."

    $Alphabet = $Upper + $Lower + $Numbers + $Special

    $Password = New-Object `
        System.Security.SecureString

    do {
        $Password.Clear()

        $HasUpper = $false
        $HasLower = $false
        $HasNumber = $false
        $HasSpecial = $false

        for ($i = 0; $i -lt $PasswordLength; $i++) {

            $Index = Get-DsfRandomIndex `
                -Maximum $Alphabet.Length

            $Character = $Alphabet[$Index]

            $Password.AppendChar($Character)

            if ($Upper.Contains([string]$Character)) {
                $HasUpper = $true
            }

            if ($Lower.Contains([string]$Character)) {
                $HasLower = $true
            }

            if ($Numbers.Contains([string]$Character)) {
                $HasNumber = $true
            }

            if ($Special.Contains([string]$Character)) {
                $HasSpecial = $true
            }
        }

    } until (
        $HasUpper -and
        $HasLower -and
        $HasNumber -and
        $HasSpecial
    )

    $Password.MakeReadOnly()

    return $Password
}

$Created = 0
$Preserved = 0

try {

    foreach ($Provider in $Providers) {

        $ProviderPath = Join-Path `
            $SecretRoot $Provider

        New-Item `
            -ItemType Directory `
            -Path $ProviderPath `
            -Force | Out-Null

        foreach ($Environment in $Environments) {

            foreach ($Responsibility in $Responsibilities) {

                $Username = "dsf_${Environment}_${Responsibility}"

                $FileName = "${Environment}-${Responsibility}.xml"

                $FilePath = Join-Path `
                    $ProviderPath $FileName

                if (Test-Path -LiteralPath $FilePath) {

                    Write-Host `
                        "[PRESERVADO] $Provider / $Username" `
                        -ForegroundColor Yellow

                    $Preserved++
                    continue
                }

                $SecurePassword = New-DsfSecurePassword

                try {

                    $Credential = New-Object `
                        System.Management.Automation.PSCredential(
                            $Username,
                            $SecurePassword
                        )

                    $Credential | Export-Clixml `
                        -LiteralPath $FilePath `
                        -NoClobber

                    Write-Host `
                        "[CRIADO] $Provider / $Username" `
                        -ForegroundColor Green

                    $Created++

                }
                finally {
                    $SecurePassword.Dispose()
                }
            }
        }
    }

}
finally {
    $Rng.Dispose()
}

Write-Host ""
Write-Host "Provisionamento local de credenciais"
Write-Host "-----------------------------------"
Write-Host "Criadas    : $Created"
Write-Host "Preservadas: $Preserved"
Write-Host "Total      : $($Created + $Preserved)"
Write-Host ""
Write-Host "Diretorio: $SecretRoot"
