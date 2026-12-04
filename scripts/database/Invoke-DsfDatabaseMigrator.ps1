param(
 [Parameter(Mandatory=$true)][ValidateSet('SqlServer','PostgreSql')][string]$Provider,
 [ValidateSet('Test')][string]$Environment='Test',
 [ValidateSet('Validate','Plan','Apply')][string]$Mode='Validate'
)
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$project=Join-Path $root 'tools/DSF.DatabaseMigrator/DSF.DatabaseMigrator.csproj'
$providerName=$Provider.ToLowerInvariant()
if(Test-Path Env:DSF_MIGRATOR_PASSWORD){throw 'Inherited credential rejected.'}
$credential=$null
try {
 & dotnet build $project --nologo
 if($LASTEXITCODE -ne 0){throw 'Build failed.'}
 if($Mode -ne 'Validate'){
  $path=Join-Path $env:LOCALAPPDATA "DSF/Business/secrets/$providerName/test-migrator.xml"
  $credential=Import-Clixml -LiteralPath $path
  if($credential -isnot [PSCredential] -or $credential.UserName -cne 'dsf_test_migrator'){throw 'Invalid credential identity.'}
  $env:DSF_MIGRATOR_PASSWORD=$credential.GetNetworkCredential().Password
 }
 $reports=Join-Path $root '_local/reports'
 New-Item -ItemType Directory -Force -Path $reports | Out-Null
 $report=Join-Path $reports ("migrator-{0}-{1}.log" -f $providerName,[guid]::NewGuid())
 $previous=$ErrorActionPreference
 try {
  $ErrorActionPreference='Continue'
  & dotnet (Join-Path $root 'tools/DSF.DatabaseMigrator/bin/Debug/net10.0/DSF.DatabaseMigrator.dll') $providerName $Mode (Join-Path $root 'database') 2>&1 | Tee-Object -FilePath $report
  $code=$LASTEXITCODE
 } finally {$ErrorActionPreference=$previous}
 Write-Host "Report: $report"
 exit $code
} finally {
 Remove-Item Env:DSF_MIGRATOR_PASSWORD -ErrorAction SilentlyContinue
 if($null -ne $credential){$credential.Password.Dispose()}
}
