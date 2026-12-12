[CmdletBinding()]
param (
    [ValidateSet('Test')]
    [string]$Environment = 'Test',
    [Parameter(Mandatory = $true)]
    [ValidateSet('SqlServer', 'PostgreSql')]
    [string]$Provider,
    [ValidateSet('criar-implantador')]
    [string]$Command = 'criar-implantador',
    [ValidateSet('IdentityMismatch', 'Cancel', 'Create')]
    [string]$Scenario = 'Cancel'
)

Set-StrictMode -Version Latest

$ErrorActionPreference = 'Stop'

$repoRoot = (
    Resolve-Path (
        Join-Path $PSScriptRoot '..\..'
    )
).Path

$toolPath = Join-Path $repoRoot 'tools\DSF.SecurityManager'

$toolDll = Join-Path $toolPath `
    'bin\Debug\net10.0\DSF.SecurityManager.dll'

$guardPath = Join-Path $repoRoot `
    'scripts\common\DsfEnvironmentGuard.psm1'

$credential = $null
$password = $null
$process = $null
$startInfo = $null
$exitCode = 1

try {
    if (-not (Test-Path -LiteralPath $toolDll -PathType Leaf)) {
        throw "SecurityManager nao compilado. Execute o build autorizado."
    }

    if (-not (Test-Path -LiteralPath $guardPath -PathType Leaf)) {
        throw "Modulo de protecao de ambientes nao encontrado."
    }

    Import-Module $guardPath -ErrorAction Stop

    $guardEnvironment = 'Test'
    $environmentKey = 'test'
    $aspEnvironment = 'Test'

    $policy = Get-DsfEnvironmentPolicy `
        -Environment $guardEnvironment

    $databaseName = $policy.Database

    $expectedUsername = "dsf_${environmentKey}_app"

    if ($Provider -ieq 'SqlServer') {
        $providerName = 'SqlServer'
        $providerFolder = 'sqlserver'
        $databaseServer = '.\SQLEXPRESS'
        $databasePort = $null
        $guardPort = 0
    }
    else {
        $providerName = 'PostgreSql'
        $providerFolder = 'postgresql'
        $databaseServer = 'localhost'
        $databasePort = '5432'
        $guardPort = 5432
    }

    $ExpectedEnvironmentId = [Guid](Get-DsfTestBinding -Provider $providerFolder)
    if ($Scenario -eq 'IdentityMismatch') {
        do { $wrongId = [Guid]::NewGuid() } while ($wrongId -eq $ExpectedEnvironmentId)
        $ExpectedEnvironmentId = $wrongId
    }

    Assert-DsfExecutionTarget `
        -Provider $providerName `
        -Environment $guardEnvironment `
        -Server $databaseServer `
        -Database $databaseName `
        -Operation 'Connection' `
        -Port $guardPort

    $secretsRoot = Join-Path $env:LOCALAPPDATA `
        'DSF\Business\secrets'

    $providerPath = Join-Path $secretsRoot `
        $providerFolder

    $credentialPath = Join-Path $providerPath `
        "$environmentKey-app.xml"

    if (-not (Test-Path -LiteralPath $credentialPath -PathType Leaf)) {
        throw "Credencial de aplicacao nao encontrada."
    }

    $credential = Import-Clixml `
        -LiteralPath $credentialPath

    if ($credential -isnot [PSCredential]) {
        throw "Formato de credencial invalido."
    }

    Assert-DsfCredentialIdentity `
        -Environment $guardEnvironment `
        -Role 'App' `
        -UserName $credential.UserName

    $password = $credential.GetNetworkCredential().Password

    if ([string]::IsNullOrWhiteSpace($password)) {
        throw "Credencial de aplicacao vazia."
    }

    $dotnet = Get-Command dotnet.exe `
        -CommandType Application `
        -ErrorAction Stop

    $startInfo = New-Object System.Diagnostics.ProcessStartInfo

    $startInfo.FileName = $dotnet.Source
    $startInfo.WorkingDirectory = $toolPath
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $false

    $startInfo.Arguments = (
        '"{0}" {1} {2}' -f $toolDll, $Command, $Scenario
    )

    $childEnvironment = $startInfo.EnvironmentVariables

    $inheritedKeys = @($childEnvironment.Keys)

    foreach ($key in $inheritedKeys) {
        if (
            $key -match '^(Database|Environment|ConnectionStrings)(:|__)' -or
            $key -match '^DSF_' -or
            $key -match '^(ASPNETCORE|DOTNET)_(Database|Environment|ConnectionStrings)(:|__)' -or
            $key -match '^(ASPNETCORE|DOTNET)_(URLS|HTTP_PORTS|HTTPS_PORTS|ENVIRONMENT)$' -or
            $key -match '^(SQLCMDPASSWORD|PGPASSWORD|PGSERVICE|PGOPTIONS|PGHOSTADDR|PGCONNECT_TIMEOUT)$'
        ) {
            $childEnvironment.Remove($key)
        }
    }

    $childEnvironment['DOTNET_ENVIRONMENT'] = $aspEnvironment
    $childEnvironment['ASPNETCORE_ENVIRONMENT'] = $aspEnvironment

    $childEnvironment['Environment__Name'] = $aspEnvironment
    $childEnvironment['Environment__Enabled'] = 'true'

    $childEnvironment['Database__Provider'] = $providerName
    $childEnvironment['Database__Server'] = $databaseServer
    $childEnvironment['Database__Name'] = $databaseName
    $childEnvironment['Database__Username'] = $expectedUsername

    $childEnvironment['Database__ExpectedEnvironmentId'] = `
        $ExpectedEnvironmentId.ToString('D')

    if ($null -ne $databasePort) {
        $childEnvironment['Database__Port'] = $databasePort
    }

    $childEnvironment['DSF_DATABASE_PASSWORD'] = $password

    Write-Host "`n=== DSF SECURITY MANAGER - TEST ===" `
        -ForegroundColor Cyan

    Write-Host "Ambiente : $aspEnvironment"
    Write-Host "Provedor : $providerName"
    Write-Host "Servidor : $databaseServer"
    Write-Host "Banco    : $databaseName"
    Write-Host "Usuario  : $expectedUsername"
    Write-Host "Cenario  : $Scenario"
    if ($Scenario -eq 'Create') {
        Write-Host "Criacao autorizada exclusivamente em TEST." `
            -ForegroundColor Yellow
    }
    else {
        Write-Host "Cenario sem autorizacao de persistencia." `
            -ForegroundColor Cyan
    }

    $process = [System.Diagnostics.Process]::Start(
        $startInfo
    )

    $childEnvironment.Remove('DSF_DATABASE_PASSWORD')

    $password = $null
    $credential = $null

    if ($null -eq $process) {
        throw "Nao foi possivel iniciar o SecurityManager."
    }

    $process.WaitForExit()

    $exitCode = $process.ExitCode
    Write-Host "ExitCode: $exitCode"
}
catch {
    Write-Error -Message ("Falha no executor: " + $_.Exception.GetType().Name) -ErrorAction Continue
    $exitCode = 1
}
finally {
    try {
        if ($null -ne $process) {
            try {
                if (-not $process.HasExited) {
                    $process.Kill()
                    $process.WaitForExit()
                }
            }
            finally {
                $process.Dispose()
            }
        }
    }
    finally {
        if ($null -ne $startInfo) {
            $startInfo.EnvironmentVariables.Remove(
                'DSF_DATABASE_PASSWORD'
            )
        }

        $password = $null
        $credential = $null
        $startInfo = $null
        $process = $null
    }
}

exit $exitCode
