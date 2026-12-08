# DSF Business - PostgreSQL security snapshot
# Versao: 1.0.0
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [ValidateSet('Before', 'After')][string]$Stage,
    [string]$AdminCredentialPath = ''
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$credential = $null
$ownsPassword = $false
$exitCode = 1
function Read-DsfJson {
    param([string]$Database, [string]$Sql)
    # Use a literal dollar-quoted guard to avoid PowerShell interpolation.
    $guard = @'
DO $guard$ BEGIN
 IF current_database() <> '__DB__' OR session_user <> 'postgres' OR current_user <> 'postgres'
 OR NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname=current_user AND rolsuper)
 THEN RAISE EXCEPTION 'Identidade ou banco divergente'; END IF;
END $guard$;
'@
    $guard = $guard.Replace('__DB__', $Database)
    $output = & $psql -h localhost -p 5432 -U postgres -d $Database -w -X -q -t -A -v ON_ERROR_STOP=1 -c 'BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY; SET LOCAL TIME ZONE ''UTC'';' -c $guard -c $Sql -c 'COMMIT;'
    $code = $LASTEXITCODE
    if ($code -ne 0) {
        throw "Falha psql em $Database (codigo $code)."
    }
    $json = ($output -join "`n").Trim()
    if ([string]::IsNullOrWhiteSpace($json)) {
        throw "Captura vazia: $Database"
    }
    return (ConvertFrom-Json -InputObject $json)
}
try {
    if ($env:OS -ne 'Windows_NT') {
        throw 'Windows e DPAPI requeridos.'
    }
    if ($null -ne [Environment]::GetEnvironmentVariable('PGPASSWORD', 'Process')) {
        throw 'PGPASSWORD preexistente.'
    }
    $psql = (Get-Command psql -CommandType Application | Select-Object -First 1).Source
    $root = Join-Path $env:LOCALAPPDATA 'DSF\Business\validation\idempotency'
    $dir = Join-Path $root $Stage.ToLowerInvariant()
    $file = Join-Path $dir 'postgresql.json'
    if (Test-Path -LiteralPath $file) {
        throw 'Snapshot ja existente. Nenhum arquivo sobrescrito.'
    }
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
        throw 'Diretorio de evidencias inexistente.'
    }
    if (-not $AdminCredentialPath) {
        $secretRoot = Join-Path $env:LOCALAPPDATA 'DSF\Business\secrets\postgresql'
        $candidates = @(Get-ChildItem -LiteralPath $secretRoot -Filter '*.xml' -File -Recurse | Where-Object {
            $_.Name -notin @('dev-app.xml', 'dev-migrator.xml', 'test-app.xml', 'test-migrator.xml')
        })
        if ($candidates.Count -ne 1) {
            throw 'Informe -AdminCredentialPath com o XML administrativo existente.'
        }
        $AdminCredentialPath = $candidates[0].FullName
    }
    $credential = Import-Clixml -LiteralPath $AdminCredentialPath
    if ($credential -isnot [PSCredential] -or
        $credential.UserName -cne 'postgres' -or
        $credential.Password.Length -eq 0) {
        throw 'Credencial administrativa invalida.'
    }
    [Environment]::SetEnvironmentVariable('PGPASSWORD', $credential.GetNetworkCredential().Password, 'Process')
    $ownsPassword = $true
    $cluster = Read-DsfJson postgres @'
WITH roles AS (
 SELECT oid, rolname AS name, rolcanlogin, rolsuper, rolinherit, rolcreaterole,
 rolcreatedb, rolreplication, rolbypassrls, rolconnlimit, rolvaliduntil
 FROM pg_roles WHERE rolname IN ('dsf_dev_app','dsf_dev_migrator','dsf_test_app','dsf_test_migrator',
 'dsf_dev_app_role','dsf_dev_migrator_role','dsf_test_app_role','dsf_test_migrator_role')
), memberships AS (
 SELECT m.oid, r.rolname AS role_name, u.rolname AS member_name, g.rolname AS grantor,
 m.admin_option,m.inherit_option,m.set_option
 FROM pg_auth_members m JOIN pg_roles r ON r.oid=m.roleid JOIN pg_roles u ON u.oid=m.member
 JOIN pg_roles g ON g.oid=m.grantor WHERE m.roleid IN (SELECT oid FROM roles) OR m.member IN (SELECT oid FROM roles)
)
SELECT json_build_object('roles',COALESCE((SELECT json_agg(roles ORDER BY name) FROM roles),'[]'::json),
 'memberships',COALESCE((SELECT json_agg(memberships ORDER BY role_name,member_name,grantor,oid) FROM memberships),'[]'::json));
'@
    if (@($cluster.roles).Count -ne 8) {
        throw 'Esperadas oito roles DSF.'
    }
    $databases = @()
    foreach ($db in @('dsf_business_dev', 'dsf_business_test')) {
        $data = Read-DsfJson $db @'
WITH roles AS (
 SELECT oid,rolname FROM pg_roles WHERE rolname IN ('dsf_dev_app','dsf_dev_migrator','dsf_test_app','dsf_test_migrator',
 'dsf_dev_app_role','dsf_dev_migrator_role','dsf_test_app_role','dsf_test_migrator_role')
), db AS (
 SELECT oid,datname AS name,datdba,datallowconn,datconnlimit,datacl::text AS acl
 FROM pg_database WHERE datname=current_database()
), schemas AS (
 SELECT oid,nspname AS name,nspowner,nspacl::text AS acl FROM pg_namespace
 WHERE nspname NOT IN ('pg_catalog','information_schema') AND nspname NOT LIKE 'pg_%'
), db_acl AS (
 SELECT a.grantor,a.grantee,a.privilege_type,a.is_grantable FROM pg_database d
 CROSS JOIN LATERAL aclexplode(COALESCE(d.datacl,acldefault('d',d.datdba))) a WHERE d.datname=current_database()
), schema_acl AS (
 SELECT n.nspname AS schema_name,a.grantor,a.grantee,a.privilege_type,a.is_grantable
 FROM pg_namespace n JOIN schemas s ON s.oid=n.oid
 CROSS JOIN LATERAL aclexplode(COALESCE(n.nspacl,acldefault('n',n.nspowner))) a
), effective_db AS (
 SELECT r.rolname AS role_name,has_database_privilege(r.oid,d.oid,'CONNECT') AS conectar,
 has_database_privilege(r.oid,d.oid,'CREATE') AS criar_schema,
 has_database_privilege(r.oid,d.oid,'TEMPORARY') AS criar_temporarios FROM roles r CROSS JOIN db d
), effective_schema AS (
 SELECT r.rolname AS role_name,s.name AS schema_name,has_schema_privilege(r.oid,s.oid,'USAGE') AS utilizar,
 has_schema_privilege(r.oid,s.oid,'CREATE') AS criar_objetos FROM roles r CROSS JOIN schemas s
), defaults AS (
 SELECT d.oid,d.defaclrole,d.defaclnamespace,d.defaclobjtype,d.defaclacl::text AS acl FROM pg_default_acl d
), settings AS (
 SELECT s.setdatabase,s.setrole,ARRAY(SELECT split_part(v,'=',1) FROM unnest(s.setconfig) v ORDER BY split_part(v,'=',1)) AS setting_names
 FROM pg_db_role_setting s WHERE s.setdatabase IN (0,(SELECT oid FROM db)) AND (s.setrole=0 OR s.setrole IN (SELECT oid FROM roles))
)
SELECT json_build_object('database',(SELECT row_to_json(db) FROM db),
 'schemas',COALESCE((SELECT json_agg(schemas ORDER BY name) FROM schemas),'[]'::json),
 'database_permissions',COALESCE((SELECT json_agg(db_acl ORDER BY grantor,grantee,privilege_type,is_grantable) FROM db_acl),'[]'::json),
 'schema_permissions',COALESCE((SELECT json_agg(schema_acl ORDER BY schema_name,grantor,grantee,privilege_type,is_grantable) FROM schema_acl),'[]'::json),
 'effective_database_permissions',COALESCE((SELECT json_agg(effective_db ORDER BY role_name) FROM effective_db),'[]'::json),
 'effective_schema_permissions',COALESCE((SELECT json_agg(effective_schema ORDER BY role_name,schema_name) FROM effective_schema),'[]'::json),
 'default_privileges',COALESCE((SELECT json_agg(defaults ORDER BY oid) FROM defaults),'[]'::json),
 'setting_names',COALESCE((SELECT json_agg(settings ORDER BY setdatabase,setrole) FROM settings),'[]'::json));
'@
        if ($data.database.name -cne $db -or @($data.effective_database_permissions).Count -ne 8 -or @($data.schemas | Where-Object {
            $_.name -eq 'public' -or $_.name -eq 'extensoes'
        }).Count -ne 2) {
            throw "Snapshot incompleto: $db"
        }
        $databases += $data
        Write-Host "[OK] $db" -ForegroundColor Green
    }
    $snapshot = [pscustomobject][ordered]@{
        format_version = 1;
        provider = 'postgresql';
        server = 'localhost:5432';
        roles = @($cluster.roles);
        memberships = @($cluster.memberships);
        databases = $databases
    }
    $json = ConvertTo-Json -InputObject $snapshot -Depth 20
    $bytes = [Text.Encoding]::UTF8.GetBytes($json)
    $stream = [IO.File]::Open($file, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try {
        $stream.Write($bytes, 0, $bytes.Length)
    } finally {
        $stream.Dispose()
    }
    Write-Host "[OK] Snapshot: $file" -ForegroundColor Green
    Write-Host 'Roles: 8 | Bancos: 2' -ForegroundColor Green
    $exitCode = 0
} catch {
    Write-Host "[FALHA] $($_.Exception.Message)" -ForegroundColor Red
} finally {
    if ($ownsPassword) {
        [Environment]::SetEnvironmentVariable('PGPASSWORD', $null, 'Process')
    }
    if ($credential -is [PSCredential]) {
        $credential.Password.Dispose()
    }
}
exit $exitCode
