# DSF semantic tests v0.1.3 - TEST only
[CmdletBinding()]
param([ValidateSet('SqlServer','PostgreSql','All')][string]$Provider='All')
$selectedProviders=@(switch($Provider){'SqlServer'{'sqlserver'} 'PostgreSql'{'postgresql'} 'All'{'sqlserver';'postgresql'}})
$expectedCount=12*$selectedProviders.Count
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
Import-Module (Join-Path $root 'scripts/common/DsfEnvironmentGuard.psm1') -Force
$dir=Join-Path $PSScriptRoot 'semantics'
$expected=Get-Content (Join-Path $dir 'Expected.json') -Raw | ConvertFrom-Json
$manifest=Get-Content (Join-Path $root 'database/manifest.json') -Raw | ConvertFrom-Json
if($manifest.database_revision -cne 'MI00010' -or @($manifest.scripts).Count -ne 10){throw 'Unexpected revision'}
foreach($s in $manifest.scripts){foreach($p in 'sqlserver','postgresql'){$e=$s.providers.$p;if($e.path -cne "$p/migrations/$($s.code).sql" -or (Get-FileHash (Join-Path $root ('database/'+$e.path))).Hash -ine $e.sha256){throw 'Migration checksum mismatch'}}}
foreach($v in 'SQLCMDPASSWORD','PGPASSWORD','PGHOSTADDR','PGSERVICE','PGOPTIONS','PGPASSFILE','PGSSLMODE'){if(Test-Path "Env:$v"){throw "Inherited environment: $v"}}
$reportDir=Join-Path $root '_local/reports/structure'; New-Item -ItemType Directory -Force $reportDir | Out-Null
$report=[ordered]@{revision='MI00010';executorVersion='0.1.3';selectedProviders=$selectedProviders;expectedCount=$expectedCount;status='incomplete';results=@();history=@()}
function Invoke-Probe($file){
 $old=$ErrorActionPreference
 try{$ErrorActionPreference='Continue'
 if($p -eq 'sqlserver'){$lines=& sqlcmd -I -S '.\SQLEXPRESS' -d dsf_business_test -U $cred.UserName -C -b -y 0 -i $file 2>&1}
 else{$lines=& psql -X -w -h localhost -p 5432 -d dsf_business_test -U $cred.UserName -qAt -v ON_ERROR_STOP=1 -f $file 2>&1}
 $exit=$LASTEXITCODE
 return [pscustomobject]@{code=$exit;text=($lines | ForEach-Object { $_.ToString() }) -join "`n"}
 }finally{$ErrorActionPreference=$old}
}
try{
 foreach($p in $selectedProviders){
 $guardProvider=if($p -eq 'sqlserver'){'SqlServer'}else{'PostgreSql'}
 $server=if($p -eq 'sqlserver'){'.\SQLEXPRESS'}else{'localhost'}
 $port=if($p -eq 'sqlserver'){0}else{5432}
 Assert-DsfExecutionTarget -Provider $guardProvider -Environment Test -Server $server -Database dsf_business_test -Operation IntegrationTest -Port $port
 $cred=Import-Clixml (Join-Path $env:LOCALAPPDATA "DSF/Business/secrets/$p/test-migrator.xml")
 if($cred -isnot [PSCredential]){throw 'Invalid credential'}
 Assert-DsfCredentialIdentity -Environment Test -Role Migrator -UserName $cred.UserName
 try{
 if($p -eq 'sqlserver'){$env:SQLCMDPASSWORD=$cred.GetNetworkCredential().Password}else{$env:PGPASSWORD=$cred.GetNetworkCredential().Password}
 $before=Invoke-Probe (Join-Path $dir "$p/History.sql");if($before.code -ne 0){throw 'History snapshot failed'}
 try{for($i=1;$i -le 12;$i++){
 $id='TS{0:D2}' -f $i; $want=$expected.$p[$i-1];$r=Invoke-Probe (Join-Path $dir "$p/$id.sql")
 $marker=[regex]::Match($r.text,"DSF_RESULT\|$id\|([^\r\n]+)")
 $actual=$marker.Groups[1].Value.Trim();$rollback=$r.text.Contains("DSF_ROLLBACK|$id")
 $status=if($r.code -ne 0 -or !$marker.Success -or !$rollback){'execution-error'}elseif($actual -ceq $want -or ($want -ne 'accepted' -and $actual -match ('(?<![a-zA-Z0-9_])'+[regex]::Escape($want)+'(?![a-zA-Z0-9_])'))){'passed'}else{'divergent'}
 $report.results += [pscustomobject]@{provider=$p;id=$id;expected=$want;actual=$actual;status=$status;rollback=$rollback;exitCode=$r.code;output=$r.text}
 Write-Host "$p $id $status"
 }}finally{$after=Invoke-Probe (Join-Path $dir "$p/History.sql");$same=$after.code -eq 0 -and $before.text -ceq $after.text;$report.history += [pscustomobject]@{provider=$p;preserved=$same};if(!$same){throw 'History changed or snapshot failed'}}
 }finally{Remove-Item Env:SQLCMDPASSWORD,Env:PGPASSWORD -ErrorAction SilentlyContinue;$cred=$null}
 }
 $report.status=if($report.results.Count -eq $expectedCount -and @($report.results | Where-Object status -ne 'passed').Count -eq 0){'passed'}else{'review-required'}
}finally{$path=Join-Path $reportDir ('semantics-'+[guid]::NewGuid().ToString('N')+'.json');$report | ConvertTo-Json -Depth 10 | Set-Content -Encoding UTF8 $path;Write-Host $path}
if($report.status -ne 'passed'){exit 1};exit 0
