using System.Data.Common;
using System.Diagnostics;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using Dapper;
using Microsoft.Data.SqlClient;
using Npgsql;

return await Migrator.Run(args);

public record Migration(string Code, string Description, string Hash, string Sql);
public static class Catalog
{
    public static List<Migration> Load(string root, string provider)
    {
        if (provider is not ("sqlserver" or "postgresql")) throw new InvalidDataException("Provider invalid.");
        using var doc = JsonDocument.Parse(File.ReadAllBytes(Path.Combine(root,"manifest.json")));
        var m = doc.RootElement;
        if (m.GetProperty("format_version").GetInt32()!=1) throw new InvalidDataException("Manifest version invalid.");
        var result = new List<Migration>();
        var seen = new HashSet<string>(StringComparer.Ordinal);
        foreach(var s in m.GetProperty("scripts").EnumerateArray())
        {
            var code=s.GetProperty("code").GetString()!;
            if (!Regex.IsMatch(code,@"\AMI[0-9]{5}\z") || code=="MI00000" || !seen.Add(code) || s.GetProperty("category").GetString()!="MI" || !s.GetProperty("transactional").GetBoolean()) throw new InvalidDataException("Invalid migration.");
            if ((result.Count==0)!=(code=="MI00001") || s.GetProperty("bootstrap").GetBoolean()!=(code=="MI00001") || (result.Count>0 && string.CompareOrdinal(result[^1].Code,code)>=0)) throw new InvalidDataException("Invalid order/bootstrap.");
            foreach(var d in s.GetProperty("dependencies").EnumerateArray()) if(d.GetString()==code || !seen.Contains(d.GetString()!)) throw new InvalidDataException("Invalid dependency.");
            var description=s.GetProperty("description").GetString()!;
            if(string.IsNullOrWhiteSpace(description)||description.Length>250) throw new InvalidDataException("Invalid description.");
            Migration? selected=null;
            foreach(var p in new[]{"sqlserver","postgresql"})
            {
                var item=s.GetProperty("providers").GetProperty(p);
                var relative=$"{p}/migrations/{code}.sql";
                if(item.GetProperty("path").GetString()!=relative) throw new InvalidDataException("Invalid path.");
                var path=Path.GetFullPath(Path.Combine(root,relative));
                for(var f=new FileInfo(path) as FileSystemInfo; f!=null; f=f is FileInfo fi?fi.Directory:((DirectoryInfo)f).Parent) if((f.Attributes & FileAttributes.ReparsePoint)!=0) throw new InvalidDataException("Linked path rejected.");
                var bytes=File.ReadAllBytes(path);
                var hash=Convert.ToHexStringLower(SHA256.HashData(bytes));
                if(hash!=item.GetProperty("sha256").GetString()) throw new InvalidDataException("Checksum mismatch: "+code);
                var sql=new UTF8Encoding(false,true).GetString(bytes);
                if(p==provider) selected=new(code,description,hash,sql);
            }
            result.Add(selected!);
        }
        if(result.Count==0 || m.GetProperty("database_revision").GetString()!=result[^1].Code) throw new InvalidDataException("Invalid revision.");
        return result;
    }
}
public static class Migrator
{
    public static async Task<int> Run(string[] args)
    {
        var correlation=Guid.CreateVersion7();
        try
        {
            if(args.Length!=3 || args[0] is not ("sqlserver" or "postgresql") || args[1] is not ("Validate" or "Plan" or "Apply")) throw new InvalidDataException("Invalid arguments.");
            var provider=args[0]; var mode=args[1]; var root=Path.GetFullPath(args[2]);
            var migrations=Catalog.Load(root,provider);
            Console.WriteLine($"Manifest OK: {migrations.Count} migration(s)");
            if(mode=="Validate") return 0;
            const string db="dsf_business_test", user="dsf_test_migrator";
            var password=Environment.GetEnvironmentVariable("DSF_MIGRATOR_PASSWORD");
            Environment.SetEnvironmentVariable("DSF_MIGRATOR_PASSWORD",null);
            if(string.IsNullOrEmpty(password)) throw new InvalidDataException("Missing credential.");
            bool sql=provider=="sqlserver";
            await using DbConnection c=sql ? new SqlConnection(new SqlConnectionStringBuilder{DataSource=@".\SQLEXPRESS",InitialCatalog=db,UserID=user,Password=password,Encrypt=true,TrustServerCertificate=true,Pooling=false,ConnectTimeout=10}.ConnectionString) : new NpgsqlConnection(new NpgsqlConnectionStringBuilder{Host="localhost",Port=5432,Database=db,Username=user,Password=password,Pooling=false,Timeout=10,IncludeErrorDetail=false}.ConnectionString);
            await c.OpenAsync();
            var guardParameters = new { db, user, machine = Environment.MachineName.ToUpperInvariant() };
            if (sql)
            {
                const string guard = "SELECT CASE WHEN DB_NAME() COLLATE Latin1_General_100_BIN2=@db THEN 1 ELSE 0 END AS [database], CASE WHEN ORIGINAL_LOGIN() COLLATE Latin1_General_100_BIN2=@user THEN 1 ELSE 0 END AS [original_login], CASE WHEN SUSER_SNAME() COLLATE Latin1_General_100_BIN2=@user THEN 1 ELSE 0 END AS [effective_login], CASE WHEN USER_NAME() COLLATE Latin1_General_100_BIN2=@user THEN 1 ELSE 0 END AS [database_user], CASE WHEN UPPER(CONVERT(nvarchar(128),SERVERPROPERTY('MachineName')))=@machine THEN 1 ELSE 0 END AS [machine], CASE WHEN CONVERT(nvarchar(128),SERVERPROPERTY('InstanceName')) COLLATE Latin1_General_100_BIN2=N'SQLEXPRESS' THEN 1 ELSE 0 END AS [instance], CASE WHEN IS_SRVROLEMEMBER('sysadmin')=0 THEN 1 ELSE 0 END AS [sysadmin], CASE WHEN IS_SRVROLEMEMBER('securityadmin')=0 THEN 1 ELSE 0 END AS [securityadmin], CASE WHEN IS_SRVROLEMEMBER('serveradmin')=0 THEN 1 ELSE 0 END AS [serveradmin], CASE WHEN IS_SRVROLEMEMBER('setupadmin')=0 THEN 1 ELSE 0 END AS [setupadmin], CASE WHEN IS_SRVROLEMEMBER('processadmin')=0 THEN 1 ELSE 0 END AS [processadmin], CASE WHEN IS_SRVROLEMEMBER('diskadmin')=0 THEN 1 ELSE 0 END AS [diskadmin], CASE WHEN IS_SRVROLEMEMBER('dbcreator')=0 THEN 1 ELSE 0 END AS [dbcreator], CASE WHEN IS_SRVROLEMEMBER('bulkadmin')=0 THEN 1 ELSE 0 END AS [bulkadmin], CASE WHEN IS_ROLEMEMBER('db_owner')=0 THEN 1 ELSE 0 END AS [db_owner], CASE WHEN IS_ROLEMEMBER('db_securityadmin')=0 THEN 1 ELSE 0 END AS [db_securityadmin], CASE WHEN HAS_PERMS_BY_NAME(NULL,NULL,'CONTROL SERVER')=0 THEN 1 ELSE 0 END AS [control_server], CASE WHEN HAS_PERMS_BY_NAME(DB_NAME(),'DATABASE','CONTROL')=0 THEN 1 ELSE 0 END AS [control_database], CASE WHEN HAS_PERMS_BY_NAME(NULL,NULL,'ALTER ANY LOGIN')=0 THEN 1 ELSE 0 END AS [alter_login], CASE WHEN HAS_PERMS_BY_NAME(DB_NAME(),'DATABASE','ALTER ANY USER')=0 THEN 1 ELSE 0 END AS [alter_user], CASE WHEN HAS_PERMS_BY_NAME(DB_NAME(),'DATABASE','ALTER ANY ROLE')=0 THEN 1 ELSE 0 END AS [alter_role]";
                var checks = (IDictionary<string, object>)await c.QuerySingleAsync(guard, guardParameters);
                var rejected = checks.Where(x => x.Value is not int value || value != 1).Select(x => x.Key).ToArray();
                if (checks.Count != 21 || rejected.Length != 0)
                    throw new InvalidDataException("Connected target rejected: " + string.Join(", ", rejected));
            }
            else
            {
                const string guard = "SELECT CASE WHEN current_database()=@db AND session_user=@user AND current_user=@user AND inet_server_addr() IN ('127.0.0.1'::inet,'::1'::inet) AND inet_server_port()=5432 AND NOT EXISTS (SELECT 1 FROM pg_roles r WHERE pg_has_role(current_user,r.oid,'MEMBER') AND (r.rolsuper OR r.rolcreatedb OR r.rolcreaterole OR r.rolreplication OR r.rolbypassrls OR r.rolname IN ('pg_read_all_data','pg_write_all_data','pg_read_server_files','pg_write_server_files','pg_execute_server_program'))) THEN 1 ELSE 0 END";
                if (await c.ExecuteScalarAsync<int>(guard, guardParameters) != 1)
                    throw new InvalidDataException("Connected target rejected: PostgreSQL guard.");
            }
            if(sql) await c.ExecuteAsync("SET XACT_ABORT ON;");
            var lockSql=sql?"DECLARE @r int; EXEC @r=sp_getapplock @Resource='DSF.DatabaseMigrator.v1',@LockMode='Exclusive',@LockOwner='Session',@LockTimeout=5000; SELECT @r;":"SELECT CASE WHEN pg_try_advisory_lock(447710001::bigint) THEN 0 ELSE -1 END";
            if(await c.ExecuteScalarAsync<int>(lockSql)<0) throw new InvalidOperationException("Migration lock unavailable.");
            try
            {
                var exists=await c.ExecuteScalarAsync<int>(sql?"SELECT CASE WHEN OBJECT_ID('core.historico_script','U') IS NULL THEN 0 ELSE 1 END":"SELECT CASE WHEN to_regclass('core.historico_script') IS NULL THEN 0 ELSE 1 END");
                var schemas=await c.ExecuteScalarAsync<int>(sql?"SELECT COUNT(*) FROM sys.schemas WHERE name IN ('core','seguranca','auditoria','cadastro','organizacional')":"SELECT COUNT(*)::int FROM pg_namespace WHERE nspname IN ('core','seguranca','auditoria','cadastro','organizacional')");
                var history=new Dictionary<string,string>(StringComparer.Ordinal);
                if(exists==0 && schemas!=0) throw new InvalidDataException("Partial bootstrap.");
                if(exists==1)
                {
                    if(schemas!=5) throw new InvalidDataException("Missing schema.");
                    foreach(var row in await c.QueryAsync<HistoryRow>("SELECT codigo_script AS Code, checksum AS Hash, provedor AS Provider FROM core.historico_script WHERE categoria=1 AND resultado=2"))
                    { if(row.Provider!=provider || !history.TryAdd(row.Code,row.Hash)) throw new InvalidDataException("Invalid history."); }
                    if(!history.ContainsKey("MI00001")) throw new InvalidDataException("Bootstrap history missing.");
                }
                foreach(var h in history) if(!migrations.Any(m=>m.Code==h.Key && m.Hash==h.Value)) throw new InvalidDataException("History mismatch.");
                bool pending=false;
                foreach(var m in migrations){if(!history.ContainsKey(m.Code)) pending=true; else if(pending) throw new InvalidDataException("History gap.");}
                foreach(var m in migrations)
                {
                    if(history.ContainsKey(m.Code)){Console.WriteLine($"{m.Code}: APPLIED");continue;}
                    Console.WriteLine($"{m.Code}: PENDING");
                    if(mode=="Plan") continue;
                    var start=DateTimeOffset.UtcNow; var sw=Stopwatch.StartNew();
                    await using var tx=await c.BeginTransactionAsync();
                    try
                    {
                        await c.ExecuteAsync(m.Sql,transaction:tx,commandTimeout:120);
                        await c.ExecuteAsync("INSERT INTO core.historico_script (uuid,codigo_script,categoria,provedor,descricao,checksum,versao_aplicacao,iniciado_em_utc,finalizado_em_utc,duracao_ms,resultado,identidade_tecnica,correlacao_uuid) VALUES (@id,@code,1,@provider,@description,@hash,'0.1.0',@start,@end,@duration,2,@user,@correlation)",new{id=Guid.CreateVersion7(),code=m.Code,provider,description=m.Description,hash=m.Hash,start,end=DateTimeOffset.UtcNow,duration=sw.ElapsedMilliseconds,user,correlation},tx);
                    }
                    catch {await tx.RollbackAsync();throw;}
                    try {await tx.CommitAsync();} catch {throw new InvalidOperationException("Commit uncertain; inspect history before retry.");}
                    Console.WriteLine($"{m.Code}: SUCCESS");
                }
            }
            finally {await c.ExecuteAsync(sql?"EXEC sp_releaseapplock @Resource='DSF.DatabaseMigrator.v1',@LockOwner='Session';":"SELECT pg_advisory_unlock(447710001::bigint)");}
            return 0;
        }
        catch(Exception e)
        {
            // Do not emit connection strings, SQL text or provider error messages.
            var diagnostic=e is SqlException se?$"SQL error {se.Number}":e is PostgresException pe?$"PostgreSQL SQLSTATE {pe.SqlState}":e is InvalidDataException or InvalidOperationException?e.Message:e.GetType().Name;
            Console.Error.WriteLine($"FAIL {correlation}: {diagnostic}");return 1;
        }
    }
    public sealed class HistoryRow {public string Code{get;set;}="";public string Hash{get;set;}="";public string Provider{get;set;}="";}
}
