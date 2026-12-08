[CmdletBinding()]
param(
    [ValidateRange(1024, 65535)]
    [int]$HttpPort = 5100
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (
    Join-Path $PSScriptRoot '..\..'
)).Path

$runId = [Guid]::NewGuid().ToString('N')
$tempRoot = Join-Path $repoRoot '_local\temp'
$isolatedRoot = Join-Path $tempRoot "executor-$runId"
$executorPath = Join-Path $isolatedRoot 'scripts\api\Invoke-DsfApi.ps1'
$hostDirectory = Join-Path $isolatedRoot 'backend\API\DSF.API\bin\Debug\net10.0'
$buildDirectory = Join-Path $tempRoot 'executor-probe-build\bin\ExecutorProbe\debug'
$reportPath = Join-Path $repoRoot "_local\reports\ST020508-Executor-$runId.log"
$logPath = Join-Path $repoRoot "_local\logs\ST020508-Executor-$runId.log"
$secretsRoot = Join-Path $isolatedRoot 'DSF\Business\secrets'
$fakePassword = [Guid]::NewGuid().ToString('N')
$sha = [Security.Cryptography.SHA256]::Create()
try {
    $digest = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($fakePassword))).Replace('-', '')
} finally {
    $sha.Dispose()
}
$fakeEnvironmentId = [Guid]::NewGuid()
$ownsRoot = $false

$baseUrl = "http://127.0.0.1:$HttpPort"

$results = New-Object 'System.Collections.Generic.List[object]'

function Write-Report {
    param([string]$Message)

    $line = '{0} | {1}' -f (
        Get-Date -Format 'HH:mm:ss'
    ), $Message

    Add-Content -LiteralPath $reportPath `
        -Value $line -Encoding UTF8

    Write-Host $line
}

function Add-Result {
    param(
        [string]$Id,
        [bool]$Passed,
        [string]$Detail
    )

    $status = 'FAIL'

    if ($Passed) {
        $status = 'PASS'
    }

    $results.Add([PSCustomObject]@{
        Id = $Id
        Status = $status
        Detail = $Detail
    })

    Write-Report "$Id | $status | $Detail"
}

function Get-PortListeners {
    # Enumerate first: an empty selection is valid only after a successful system query.
    Get-NetTCPConnection -ErrorAction Stop | Where-Object {
        $_.State -eq 'Listen' -and $_.LocalPort -eq $HttpPort
    }
}

function Assert-PortAvailable {
    if (@(Get-PortListeners).Count -gt 0) { throw "Porta $HttpPort ocupada." }
}

function Assert-LocalPath([string]$Path) {
    $current = [IO.Path]::GetFullPath($Path)
    while ($current -ne $repoRoot) {
        if (!$current.StartsWith($repoRoot + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
            throw 'Caminho fora do repositorio.'
        }
        if (Test-Path -LiteralPath $current) {
            if ((Get-Item -LiteralPath $current -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw 'Redirecionamento de caminho recusado.'
            }
        }
        $current = Split-Path $current -Parent
    }
}

function Copy-Verified([string]$Source, [string]$Destination) {
    Assert-LocalPath $Source
    Assert-LocalPath $Destination
    $null = New-Item -ItemType Directory -Path (Split-Path $Destination) -Force
    [IO.File]::Copy($Source, $Destination, $false)
    $hash = (Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash
    if ((Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash -cne $hash) {
        throw 'Divergencia na copia isolada.'
    }
    Add-Content -LiteralPath $logPath -Value ("SHA256 {0} {1}" -f $hash, (Split-Path $Destination -Leaf))
}

function Initialize-Isolation {
    foreach ($path in $reportPath,$logPath,$isolatedRoot,$buildDirectory) { Assert-LocalPath $path }
    foreach ($path in $reportPath,$logPath) {
        $null = New-Item -ItemType Directory -Path (Split-Path $path) -Force
        $null = New-Item -ItemType File -Path $path -ErrorAction Stop
    }
    $null = New-Item -ItemType Directory -Path $isolatedRoot -ErrorAction Stop
    $script:ownsRoot = $true
    foreach ($relative in 'scripts\api\Invoke-DsfApi.ps1','scripts\common\DsfEnvironmentGuard.psm1') {
        Copy-Verified (Join-Path $repoRoot $relative) (Join-Path $isolatedRoot $relative)
    }
    foreach ($name in 'DSF.API.dll','DSF.API.deps.json','DSF.API.runtimeconfig.json') {
        Copy-Verified (Join-Path $buildDirectory $name) (Join-Path $hostDirectory $name)
    }
    $assembly = [Reflection.AssemblyName]::GetAssemblyName((Join-Path $hostDirectory 'DSF.API.dll'))
    $deps = Get-Content (Join-Path $hostDirectory 'DSF.API.deps.json') -Raw | ConvertFrom-Json
    $libraries = @($deps.libraries.PSObject.Properties.Name)
    if ($assembly.FullName -notlike 'DSF.API, Version=0.0.5.2,*' -or
        $libraries.Count -ne 1 -or $libraries[0] -cne 'DSF.API/0.0.5.2') {
        throw 'Host de teste ausente ou com dependencias inesperadas.'
    }
    if (-not ('Dsf.ExecutorTest.ProcessJob' -as [type])) {
        Add-Type -Path (Join-Path $PSScriptRoot 'fixtures\ExecutorJob.cs') -ErrorAction Stop
    }
    if (!(Test-Path -LiteralPath (Join-Path $PSHOME 'powershell.exe') -PathType Leaf)) {
        throw 'Executar com Windows PowerShell 5.1.'
    }
    $null = Get-Command dotnet.exe -CommandType Application -ErrorAction Stop
    if ($null -eq (Get-CimInstance Win32_Process -Filter "ProcessId = $PID" -OperationTimeoutSec 3 -ErrorAction Stop)) {
        throw 'Inspecao de parentesco indisponivel.'
    }
    Assert-PortAvailable
}

function New-FakeCredential {
    param(
        [string]$Provider,
        [string]$Environment,
        [string]$Username,
        [string]$Password
    )

    $providerDirectory = Join-Path $secretsRoot `
        $Provider.ToLowerInvariant()

    New-Item -ItemType Directory `
        -Path $providerDirectory -Force | Out-Null

    $credentialPath = Join-Path $providerDirectory (
        '{0}-app.xml' -f $Environment.ToLowerInvariant()
    )

    $securePassword = New-Object System.Security.SecureString

    foreach ($character in $Password.ToCharArray()) {
        $securePassword.AppendChar($character)
    }

    $securePassword.MakeReadOnly()

    try {
        $credential = New-Object `
            System.Management.Automation.PSCredential(
                $Username,
                $securePassword
            )

        $credential | Export-Clixml `
            -LiteralPath $credentialPath -Force
    }
    finally {
        $securePassword.Dispose()
    }
}

function Initialize-FakeCredentials {
    foreach ($provider in @('SqlServer', 'PostgreSql')) {
        foreach ($environment in @('Dev', 'Test')) {
            $environmentKey = $environment.ToLowerInvariant()

            New-FakeCredential `
                -Provider $provider `
                -Environment $environment `
                -Username "dsf_${environmentKey}_app" `
                -Password $fakePassword
        }
    }
}

function Get-EnvironmentSnapshot {
    $snapshot = @{}

    foreach ($entry in (
        [Environment]::GetEnvironmentVariables(
            'Process'
        ).GetEnumerator()
    )) {
        $snapshot[[string]$entry.Key] = [string]$entry.Value
    }

    return $snapshot
}

function Test-EnvironmentSnapshot {
    param([hashtable]$Before)

    $after = Get-EnvironmentSnapshot

    if ($Before.Count -ne $after.Count) {
        return $false
    }

    foreach ($key in $Before.Keys) {
        if (
            -not $after.ContainsKey($key) -or
            $Before[$key] -cne $after[$key]
        ) {
            return $false
        }
    }

    return $true
}

function Invoke-ExecutorScenario {
    param(
        [string]$Id,
        [string]$Environment = 'Dev',
        [string]$Provider = 'SqlServer',
        [Guid]$EnvironmentId = $fakeEnvironmentId,
        [bool]$ExpectedOnline = $true,
        [string]$ExpectedError = '',
        [bool]$ConflictingVariables = $false
    )

    Assert-PortAvailable

    $process = $null
    $job = $null
    $online = $false
    $assigned = $false
    $passed = $false
    $cleanupPassed = $false
    $detail = 'Falha operacional.'
    $stage = 'preparacao'
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $gate = Join-Path $isolatedRoot "$Id.ready"
    $witness = Join-Path $hostDirectory "$Id.started"

    try {
        $job = New-Object Dsf.ExecutorTest.ProcessJob
        $startInfo = New-Object System.Diagnostics.ProcessStartInfo
        $startInfo.FileName = Join-Path $PSHOME 'powershell.exe'
        $startInfo.WorkingDirectory = $isolatedRoot
        $startInfo.UseShellExecute = $false
        $startInfo.CreateNoWindow = $true
        $startInfo.RedirectStandardOutput = $true
        $startInfo.RedirectStandardError = $true
        # No descendant can be launched before assignment to this scenario's job.
        $bootstrap = @'
$ErrorActionPreference = 'Stop'
$timer = [Diagnostics.Stopwatch]::StartNew()
while (!(Test-Path -LiteralPath $env:PROBE_GATE)) {
    if ($timer.Elapsed.TotalSeconds -gt 10) { exit 2 }
    Start-Sleep -Milliseconds 50
}
& $env:PROBE_LAUNCHER -Environment $env:PROBE_ENV -Provider $env:PROBE_PROVIDER -ExpectedEnvironmentId $env:PROBE_ID -HttpPort $env:PROBE_PORT
'@
        $startInfo.Arguments = '-NoProfile -NonInteractive -EncodedCommand ' +
            [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($bootstrap))

        foreach ($key in @(
            $startInfo.EnvironmentVariables.Keys
        )) {
            if (
                $key -match '^(DSF_|ASPNETCORE_|DOTNET_)' -or
                $key -match '^(Database|Environment|ConnectionStrings|Kestrel)(:|__)' -or
                $key -match '^(PG|SQLCMDPASSWORD)'
            ) {
                $startInfo.EnvironmentVariables.Remove($key)
            }
        }

        $startInfo.EnvironmentVariables['LOCALAPPDATA'] = `
            $isolatedRoot

        foreach ($entry in @{
            PROBE_LAUNCHER = $executorPath; PROBE_ENV = $Environment; PROBE_PROVIDER = $Provider; PROBE_GATE = $gate
            PROBE_CASE = $Id; PROBE_PORT = [string]$HttpPort; PROBE_DIGEST = $digest
            PROBE_ID = $EnvironmentId.ToString('D'); PROBE_RUN = $runId
        }.GetEnumerator()) {
            $startInfo.EnvironmentVariables[$entry.Key] = $entry.Value
        }
        if ($ConflictingVariables) {
            $startInfo.EnvironmentVariables[
                'Database__Name'
            ] = 'invalid_database'

            $startInfo.EnvironmentVariables[
                'Database__Username'
            ] = 'invalid_user'

            $startInfo.EnvironmentVariables[
                'ASPNETCORE_ENVIRONMENT'
            ] = 'Production'

            $startInfo.EnvironmentVariables[
                'DSF_DATABASE_PASSWORD'
            ] = 'InvalidInheritedPassword'
        }

        $process = [Diagnostics.Process]::Start($startInfo)

        $job.Assign($process)
        $assigned = $true
        Add-Content -LiteralPath $logPath -Value "$Id launcherPid=$($process.Id) jobAssigned=True"
        [IO.File]::WriteAllText($gate, '')
        $stdoutTask = $process.StandardOutput.ReadToEndAsync()
        $stderrTask = $process.StandardError.ReadToEndAsync()

        $deadline = (Get-Date).AddSeconds(20)
        $online = $false
        $unexpectedListener = $false

        while ((Get-Date) -lt $deadline) {
            $stage = 'inspecao de listeners'
            $listeners = @(Get-PortListeners)
            if ($listeners.Count -gt 0) {
                foreach ($listener in $listeners) {
                    $stage = 'inspecao de parentesco'
                    $child = Get-CimInstance Win32_Process -Filter "ProcessId = $($listener.OwningProcess)" -OperationTimeoutSec 3 -ErrorAction Stop
                    if ($null -eq $child -or $child.ParentProcessId -ne $process.Id -or
                        $child.Name -ine 'dotnet.exe' -or $listener.LocalAddress -cne '127.0.0.1') {
                        $unexpectedListener = $true
                        break
                    }
                    $handle = Get-Process -Id $listener.OwningProcess -ErrorAction Stop
                    try {
                        if (!$job.Contains($handle)) { $unexpectedListener = $true }
                    } finally { $handle.Dispose() }
                }
                if ($unexpectedListener) { break }

                try {
                    $response = Invoke-WebRequest `
                        -Uri $baseUrl `
                        -UseBasicParsing `
                        -TimeoutSec 2

                    $body = $response.Content | ConvertFrom-Json

                    $online = (
                        $response.StatusCode -eq 200 -and
                        $body.aplicacao -eq 'DSF Business' -and
                        $body.componente -eq 'API' -and
                        $body.status -ceq 'Online' -and
                        $body.run -ceq $runId -and $body.scenario -ceq $Id -and
                        $body.pid -eq $listener.OwningProcess -and
                        (Get-Content -LiteralPath $witness -Raw) -eq [string]$body.pid
                    )
                }
                catch {
                    $online = $false
                }

                if ($online) {
                    Add-Content -LiteralPath $logPath -Value "$Id hostPid=$($body.pid) parentPid=$($process.Id) listeners=$($listeners.Count) contract=True"
                    break
                }
            }

            if ($process.HasExited) {
                break
            }

            Start-Sleep -Milliseconds 250
        }

        if ($ExpectedOnline) {
            $passed = $online -and
                -not $unexpectedListener -and
                -not $process.HasExited

            $detail = 'Inicializacao HTTP pelo executor.'
        }
        elseif ($process.HasExited) {
            if (!$stdoutTask.Wait(2000) -or !$stderrTask.Wait(2000)) { throw 'Timeout de captura.' }

            $output = $stdoutTask.GetAwaiter().GetResult()
            $errors = $stderrTask.GetAwaiter().GetResult()

            $combinedOutput = "$output`n$errors"

            $passed = (
                $process.ExitCode -ne 0 -and
                -not $online -and
                -not $unexpectedListener -and
                !(Test-Path -LiteralPath $witness) -and
                $combinedOutput -match $ExpectedError
            )

            $detail = "Rejeicao; codigo $($process.ExitCode)."
        }
        else {
            $detail = 'Rejeicao nao confirmada.'
        }
    }
    catch {
        $passed = $false
        $detail = "Falha operacional: $stage."
    }
    finally {
        try {
            if ($assigned) {
                $job.StopAndWait()
            } elseif ($null -ne $process -and !$process.HasExited) {
                # The gated process has not been released.
                $process.Kill()
            }
            if ($null -ne $process -and !$process.WaitForExit(5000)) { throw 'Timeout de encerramento.' }
            Assert-PortAvailable
            $cleanupPassed = $true
        } finally {
            if ($null -ne $job) { $job.Dispose() }
            if ($null -ne $process) { $process.Dispose() }
        }
    }
    Add-Content -LiteralPath $logPath -Value "$Id online=$online cleanup=$cleanupPassed elapsedMs=$($timer.ElapsedMilliseconds)"

    Add-Result `
        -Id $Id `
        -Passed ($passed -and $cleanupPassed) `
        -Detail $detail

    return $cleanupPassed
}

$parentSnapshot = Get-EnvironmentSnapshot
$cleanupChecks = @()

try {
    Initialize-Isolation

    Write-Report 'Inicio da homologacao do executor.'
    Write-Report 'DPAPI com credenciais exclusivamente ficticias.'

    Initialize-FakeCredentials

    $cleanupChecks += Invoke-ExecutorScenario `
        -Id 'EX01' -Environment 'Dev' -Provider 'SqlServer'

    $cleanupChecks += Invoke-ExecutorScenario `
        -Id 'EX02' -Environment 'Dev' -Provider 'PostgreSql'

    $cleanupChecks += Invoke-ExecutorScenario `
        -Id 'EX03' -Environment 'Test' -Provider 'SqlServer'

    $cleanupChecks += Invoke-ExecutorScenario `
        -Id 'EX04' -Environment 'Test' -Provider 'PostgreSql'

    $cleanupChecks += Invoke-ExecutorScenario `
        -Id 'EX05' `
        -EnvironmentId ([Guid]::Empty) `
        -ExpectedOnline $false `
        -ExpectedError 'identidade esperada do banco'

    $credentialPath = Join-Path $secretsRoot `
        'sqlserver\dev-app.xml'

    Remove-Item -LiteralPath $credentialPath

    $cleanupChecks += Invoke-ExecutorScenario `
        -Id 'EX06' `
        -ExpectedOnline $false `
        -ExpectedError 'Credencial de aplicacao nao encontrada'

    'InvalidCredentialObject' |
        Export-Clixml -LiteralPath $credentialPath

    $cleanupChecks += Invoke-ExecutorScenario `
        -Id 'EX07' `
        -ExpectedOnline $false `
        -ExpectedError 'Formato de credencial invalido'

    New-FakeCredential `
        -Provider 'SqlServer' `
        -Environment 'Dev' `
        -Username 'dsf_test_app' `
        -Password $fakePassword

    $cleanupChecks += Invoke-ExecutorScenario `
        -Id 'EX08' `
        -ExpectedOnline $false `
        -ExpectedError 'DSF-GUARD: Credential identity mismatch\.'

    New-FakeCredential `
        -Provider 'SqlServer' `
        -Environment 'Dev' `
        -Username 'dsf_dev_app' `
        -Password '   '

    $cleanupChecks += Invoke-ExecutorScenario `
        -Id 'EX09' `
        -ExpectedOnline $false `
        -ExpectedError 'Credencial de aplicacao vazia'

    Initialize-FakeCredentials

    $cleanupChecks += Invoke-ExecutorScenario `
        -Id 'EX10' `
        -ConflictingVariables $true
}
finally {
    if ($ownsRoot -and (Test-Path -LiteralPath $isolatedRoot)) {
        Assert-LocalPath $isolatedRoot
        if ((Split-Path $isolatedRoot -Parent) -cne $tempRoot -or (Split-Path $isolatedRoot -Leaf) -cne "executor-$runId") { throw 'Destino de limpeza inesperado.' }
        Remove-Item -LiteralPath $isolatedRoot `
            -Recurse -Force
    }
}

Add-Result `
    -Id 'EX11' `
    -Passed (
        $cleanupChecks.Count -eq 10 -and
        $cleanupChecks -notcontains $false -and
        -not (Test-Path -LiteralPath $isolatedRoot)
    ) `
    -Detail 'Processos e arquivos temporarios removidos.'

Add-Result `
    -Id 'EX12' `
    -Passed (Test-EnvironmentSnapshot -Before $parentSnapshot) `
    -Detail 'Variaveis do processo pai preservadas.'

$approved = @(
    $results | Where-Object Status -eq 'PASS'
).Count

$failed = @(
    $results | Where-Object Status -eq 'FAIL'
).Count

$results | Format-Table -AutoSize

Write-Report "Total: $($results.Count)"
Write-Report "Aprovados: $approved"
Write-Report "Reprovados: $failed"

Write-Host "`nRelatorio: $reportPath"

if ($results.Count -ne 12 -or $failed -gt 0) {
    throw 'Homologacao do executor reprovada.'
}

Write-Host '[OK] Matriz do executor aprovada.' `
    -ForegroundColor Green
