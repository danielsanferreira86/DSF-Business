[CmdletBinding()]
param(
    [ValidateRange(1024, 65535)]
    [int]$HttpPort = 5100,

    [ValidateSet('Api', 'Executor', 'Full')]
    [string]$Suite = 'Api'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Suite -eq 'Executor') {
    & (Join-Path $PSScriptRoot 'Test-DsfApiExecutor.ps1') `
        -HttpPort $HttpPort

    return
}

$repoRoot = (Resolve-Path (
    Join-Path $PSScriptRoot '..\..'
)).Path

$project = Join-Path $repoRoot 'tests/DSF.API.Tests/DSF.API.Tests.csproj'
$reports = Join-Path $repoRoot '_local/reports'
New-Item -ItemType Directory -Path $reports -Force | Out-Null
$name = 'ST020508-Startup-' + [guid]::NewGuid().ToString('N') + '.trx'

& dotnet test $project --results-directory $reports --logger "trx;LogFileName=$name"
if ($LASTEXITCODE -ne 0) {
    throw "Falha nos testes de inicialização. Resultado: $reports/$name"
}

[xml]$trx = Get-Content (Join-Path $reports $name) -Raw
$passed = @{}
foreach ($result in $trx.TestRun.Results.UnitTestResult) {
    if ($result.outcome -ne 'Passed' -or $result.testName -notmatch '\b(F\d{2})\b') {
        throw "Resultado inesperado: $($result.testName)"
    }
    $passed.Add($Matches[1], $true)
}
foreach ($i in 1..17) {
    $id = 'F{0:D2}' -f $i
    if (!$passed.ContainsKey($id)) { throw "Cenário ausente: $id" }
    Write-Host "$id | PASS"
}
if ($passed.Count -ne 17) { throw 'Quantidade inesperada de cenários.' }

if ($Suite -eq 'Full') {
    & (Join-Path $PSScriptRoot 'Test-DsfApiExecutor.ps1') `
        -HttpPort $HttpPort
}
