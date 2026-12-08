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
        if (provider is not ("sqlserver" or "postgresql"))
            throw new InvalidDataException("Provider invalid.");
        using var doc = JsonDocument.Parse(File.ReadAllBytes(Path.Combine(root, "manifest.json")));
        var m = doc.RootElement;
        if (m.GetProperty("format_version").GetInt32() != 1)
            throw new InvalidDataException("Manifest version invalid.");
        var result = new List<Migration>();
        var seen = new HashSet<string>(StringComparer.Ordinal);
        foreach (var s in m.GetProperty("scripts").EnumerateArray())
        {
            var code = s.GetProperty("code").GetString()!;
            if (!Regex.IsMatch(code, @"\AMI[0-9]{5}\z")
                || code == "MI00000"
                || !seen.Add(code)
                || s.GetProperty("category").GetString() != "MI"
                || !s.GetProperty("transactional").GetBoolean())
                throw new InvalidDataException("Invalid migration.");
            if ((result.Count == 0) != (code == "MI00001")
                || s.GetProperty("bootstrap").GetBoolean() != (code == "MI00001")
                || (result.Count > 0 && string.CompareOrdinal(result[^1].Code, code) >= 0))
                throw new InvalidDataException("Invalid order/bootstrap.");
            foreach (var d in s.GetProperty("dependencies").EnumerateArray())
                if (d.GetString() == code || !seen.Contains(d.GetString()!))
                    throw new InvalidDataException("Invalid dependency.");
            var description = s.GetProperty("description").GetString()!;
            if (string.IsNullOrWhiteSpace(description) || description.Length > 250)
                throw new InvalidDataException("Invalid description.");
            result.Add(ReadScript(root, provider, s, code, description, "migrations"));
        }

        if (result.Count == 0 || m.GetProperty("database_revision").GetString() != result[^1].Code)
            throw new InvalidDataException("Invalid revision.");
        return result;
    }
    static Migration ReadScript(string root, string provider, JsonElement s, string code, string description, string folder)
    {
        Migration? selected = null;
        foreach (var p in new[] { "sqlserver", "postgresql" })
        {
            var item = s.GetProperty("providers").GetProperty(p);
            var relative = $"{p}/{folder}/{code}.sql";
            if (item.GetProperty("path").GetString() != relative)
                throw new InvalidDataException("Invalid path.");
            var path = Path.GetFullPath(Path.Combine(root, relative));
            for (var f = new FileInfo(path) as FileSystemInfo; f != null; f = f is FileInfo fi ? fi.Directory : ((DirectoryInfo)f).Parent)
                if ((f.Attributes & FileAttributes.ReparsePoint) != 0)
                    throw new InvalidDataException("Linked path rejected.");
            var bytes = File.ReadAllBytes(path);
            var hash = Convert.ToHexStringLower(SHA256.HashData(bytes));
            if (hash != item.GetProperty("sha256").GetString())
                throw new InvalidDataException("Checksum mismatch: " + code);
            var sql = new UTF8Encoding(false, true).GetString(bytes);
            if (p == provider)
                selected = new(code, description, hash, sql);
        }


        return selected!;
    }

    public static List<Migration> LoadSeeds(string root, string provider, IReadOnlyList<Migration> migrations)
    {
        using var doc = JsonDocument.Parse(File.ReadAllBytes(Path.Combine(root, "manifest.json")));
        var seeds = new List<Migration>();
        if (!doc.RootElement.TryGetProperty("seeds", out var list))
            return seeds;
        var known = migrations.Select(m => m.Code).ToHashSet(StringComparer.Ordinal);
        foreach (var s in list.EnumerateArray())
        {
            var code = s.GetProperty("code").GetString()!;
            var description = s.GetProperty("description").GetString()!;
            if (code != $"SE{seeds.Count + 1:D5}" || s.GetProperty("category").GetString() != "SE"
                || string.IsNullOrWhiteSpace(description) || description.Length > 250
                || s.GetProperty("dependencies").GetArrayLength() == 0
                || s.GetProperty("dependencies").EnumerateArray().Any(d => !known.Contains(d.GetString()!)))
                throw new InvalidDataException("Invalid seed catalog.");
            seeds.Add(ReadScript(root, provider, s, code, description, "seeds"));
            known.Add(code);
        }
        return seeds;
    }
}

public static class Migrator
{
    public static async Task<int> Run(string[] args)
    {
        var correlation = Guid.CreateVersion7();
        try
        {
            if (args.Length != 3
                || args[0] is not ("sqlserver" or "postgresql")
                || args[1] is not ("Validate" or "Plan" or "Apply" or "Seed" or "AuditPool"))
                throw new InvalidDataException("Invalid arguments.");
            var provider = args[0];
            var mode = args[1];
            var root = Path.GetFullPath(args[2]);
            var bindingText = Environment.GetEnvironmentVariable("DSF_EXPECTED_TEST_ID");
            Environment.SetEnvironmentVariable("DSF_EXPECTED_TEST_ID", null);
            var hasBinding = Guid.TryParseExact(bindingText, "D", out var environmentId) && environmentId != Guid.Empty;
            var migrations = Catalog.Load(root, provider);
            var seeds = Catalog.LoadSeeds(root, provider, migrations);
            Console.WriteLine($"Manifest OK: {migrations.Count} migration(s)");
            if (mode == "Validate")
                return 0;
            const string db = "dsf_business_test", user = "dsf_test_migrator";
            var password = Environment.GetEnvironmentVariable("DSF_MIGRATOR_PASSWORD");
            Environment.SetEnvironmentVariable("DSF_MIGRATOR_PASSWORD", null);
            if (string.IsNullOrEmpty(password))
                throw new InvalidDataException("Missing credential.");
            bool sql = provider == "sqlserver";
            await using DbConnection c = sql
                ? new SqlConnection(new SqlConnectionStringBuilder
                {
                    DataSource = @".\SQLEXPRESS",
                    InitialCatalog = db,
                    UserID = user,
                    Password = password,
                    Encrypt = true,
                    TrustServerCertificate = true,
                    Pooling = mode == "AuditPool",
                    ConnectTimeout = 10
                }.ConnectionString)
                : new NpgsqlConnection(new NpgsqlConnectionStringBuilder
                {
                    Host = "localhost",
                    Port = 5432,
                    Database = db,
                    Username = user,
                    Password = password,
                    Pooling = mode == "AuditPool",
                    Timeout = 10,
                    IncludeErrorDetail = false
                }.ConnectionString);
            await c.OpenAsync();
            var guardParameters = new
            {
                db,
                user,
                machine = Environment.MachineName.ToUpperInvariant()
            };
            if (sql)
            {
                const string guard = """
                    SELECT
                        CASE WHEN DB_NAME() COLLATE Latin1_General_100_BIN2 = @db THEN 1 ELSE 0 END AS [database],
                        CASE WHEN ORIGINAL_LOGIN() COLLATE Latin1_General_100_BIN2 = @user THEN 1 ELSE 0 END AS [original_login],
                        CASE WHEN SUSER_SNAME() COLLATE Latin1_General_100_BIN2 = @user THEN 1 ELSE 0 END AS [effective_login],
                        CASE WHEN USER_NAME() COLLATE Latin1_General_100_BIN2 = @user THEN 1 ELSE 0 END AS [database_user],
                        CASE WHEN UPPER(CONVERT(nvarchar(128), SERVERPROPERTY('MachineName'))) = @machine THEN 1 ELSE 0 END AS [machine],
                        CASE WHEN CONVERT(nvarchar(128), SERVERPROPERTY('InstanceName')) COLLATE Latin1_General_100_BIN2 = N'SQLEXPRESS' THEN 1 ELSE 0 END AS [instance],
                        CASE WHEN IS_SRVROLEMEMBER('sysadmin') = 0 THEN 1 ELSE 0 END AS [sysadmin],
                        CASE WHEN IS_SRVROLEMEMBER('securityadmin') = 0 THEN 1 ELSE 0 END AS [securityadmin],
                        CASE WHEN IS_SRVROLEMEMBER('serveradmin') = 0 THEN 1 ELSE 0 END AS [serveradmin],
                        CASE WHEN IS_SRVROLEMEMBER('setupadmin') = 0 THEN 1 ELSE 0 END AS [setupadmin],
                        CASE WHEN IS_SRVROLEMEMBER('processadmin') = 0 THEN 1 ELSE 0 END AS [processadmin],
                        CASE WHEN IS_SRVROLEMEMBER('diskadmin') = 0 THEN 1 ELSE 0 END AS [diskadmin],
                        CASE WHEN IS_SRVROLEMEMBER('dbcreator') = 0 THEN 1 ELSE 0 END AS [dbcreator],
                        CASE WHEN IS_SRVROLEMEMBER('bulkadmin') = 0 THEN 1 ELSE 0 END AS [bulkadmin],
                        CASE WHEN IS_ROLEMEMBER('db_owner') = 0 THEN 1 ELSE 0 END AS [db_owner],
                        CASE WHEN IS_ROLEMEMBER('db_securityadmin') = 0 THEN 1 ELSE 0 END AS [db_securityadmin],
                        CASE WHEN HAS_PERMS_BY_NAME(NULL, NULL, 'CONTROL SERVER') = 0 THEN 1 ELSE 0 END AS [control_server],
                        CASE WHEN HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'CONTROL') = 0 THEN 1 ELSE 0 END AS [control_database],
                        CASE WHEN HAS_PERMS_BY_NAME(NULL, NULL, 'ALTER ANY LOGIN') = 0 THEN 1 ELSE 0 END AS [alter_login],
                        CASE WHEN HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'ALTER ANY USER') = 0 THEN 1 ELSE 0 END AS [alter_user],
                        CASE WHEN HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'ALTER ANY ROLE') = 0 THEN 1 ELSE 0 END AS [alter_role]
                    """;
                var checks = (IDictionary<string, object>)await c.QuerySingleAsync(guard, guardParameters);
                var rejected = checks.Where(x => x.Value is not int value || value != 1).Select(x => x.Key).ToArray();
                if (checks.Count != 21 || rejected.Length != 0)
                    throw new InvalidDataException("Connected target rejected: " + string.Join(", ", rejected));
            }
            else
            {
                const string guard = """
                    SELECT
                        CASE WHEN current_database() = @db
                            AND session_user = @user
                            AND current_user = @user
                            AND inet_server_addr() IN ('127.0.0.1'::inet, '::1'::inet)
                            AND inet_server_port() = 5432
                            AND NOT EXISTS (
                                SELECT 1
                                FROM pg_roles r
                                WHERE pg_has_role(current_user, r.oid, 'MEMBER')
                                  AND (
                                      r.rolsuper
                                      OR r.rolcreatedb
                                      OR r.rolcreaterole
                                      OR r.rolreplication
                                      OR r.rolbypassrls
                                      OR r.rolname IN (
                                          'pg_read_all_data', 'pg_write_all_data', 'pg_read_server_files',
                                          'pg_write_server_files', 'pg_execute_server_program'
                                      )
                                  )
                            ) THEN 1 ELSE 0
                        END
                    """;
                if (await c.ExecuteScalarAsync<int>(guard, guardParameters) != 1)
                    throw new InvalidDataException("Connected target rejected: PostgreSQL guard.");
            }

            if (mode == "AuditPool")
            {
                if (!hasBinding) throw new InvalidDataException("Missing TEST identity.");
                await AuditPool(c, environmentId);
                return 0;
            }
            if (sql)
                await c.ExecuteAsync("SET XACT_ABORT ON;");
            var lockSql = sql ? "DECLARE @r int; EXEC @r=sp_getapplock @Resource='DSF.DatabaseMigrator.v1',@LockMode='Exclusive',@LockOwner='Session',@LockTimeout=5000; SELECT @r;" : "SELECT CASE WHEN pg_try_advisory_lock(447710001::bigint) THEN 0 ELSE -1 END";
            if (await c.ExecuteScalarAsync<int>(lockSql) < 0)
                throw new InvalidOperationException("Migration lock unavailable.");
            try
            {
                var hasIdentity = await c.ExecuteScalarAsync<int>(sql
                    ? "SELECT CASE WHEN OBJECT_ID('core.identidade_ambiente','U') IS NULL THEN 0 ELSE 1 END"
                    : "SELECT CASE WHEN to_regclass('core.identidade_ambiente') IS NULL THEN 0 ELSE 1 END");
                if (hasIdentity == 1 || migrations.Any(m => m.Code == "MI00020"))
                {
                    if (!hasBinding)
                        throw new InvalidDataException("Missing trusted TEST environment binding.");
                    if (hasIdentity == 1 && await c.ExecuteScalarAsync<int>(
                        "SELECT COUNT(*) FROM core.identidade_ambiente WHERE id=1 AND uuid=@environmentId",
                        new { environmentId }) != 1)
                        throw new InvalidDataException("Persistent environment identity mismatch.");
                }
                var exists = await c.ExecuteScalarAsync<int>(sql ? "SELECT CASE WHEN OBJECT_ID('core.historico_script','U') IS NULL THEN 0 ELSE 1 END" : "SELECT CASE WHEN to_regclass('core.historico_script') IS NULL THEN 0 ELSE 1 END");
                var schemas = await c.ExecuteScalarAsync<int>(sql ? "SELECT COUNT(*) FROM sys.schemas WHERE name IN ('core','seguranca','auditoria','cadastro','organizacional')" : "SELECT COUNT(*)::int FROM pg_namespace WHERE nspname IN ('core','seguranca','auditoria','cadastro','organizacional')");
                var history = new Dictionary<string, string>(StringComparer.Ordinal);
                if (exists == 0 && schemas != 0)
                    throw new InvalidDataException("Partial bootstrap.");
                if (exists == 1)
                {
                    if (schemas != 5)
                        throw new InvalidDataException("Missing schema.");
                    foreach (var row in await c.QueryAsync<HistoryRow>("SELECT codigo_script AS Code, checksum AS Hash, provedor AS Provider FROM core.historico_script WHERE categoria=1 AND resultado=2"))
                    {
                        if (row.Provider != provider || !history.TryAdd(row.Code, row.Hash))
                            throw new InvalidDataException("Invalid history.");
                    }

                    if (!history.ContainsKey("MI00001"))
                        throw new InvalidDataException("Bootstrap history missing.");
                }

                foreach (var h in history)
                    if (!migrations.Any(m => m.Code == h.Key && m.Hash == h.Value))
                        throw new InvalidDataException("History mismatch.");
                if (history.ContainsKey("MI00020") != (hasIdentity == 1))
                    throw new InvalidDataException("Inconsistent environment identity history.");
                bool pending = false;
                foreach (var m in migrations)
                {
                    if (!history.ContainsKey(m.Code))
                        pending = true;
                    else if (pending)
                        throw new InvalidDataException("History gap.");
                }

                var seedMode = mode == "Seed";
                if (seedMode && pending)
                    throw new InvalidDataException("Seed requires the current migration revision.");
                if (seedMode)
                {
                    history.Clear();
                    foreach (var row in await c.QueryAsync<HistoryRow>("SELECT codigo_script AS Code, checksum AS Hash, provedor AS Provider FROM core.historico_script WHERE categoria=2 AND resultado=2"))
                    {
                        if (row.Provider != provider || !history.TryAdd(row.Code, row.Hash)
                            || !seeds.Any(s => s.Code == row.Code && s.Hash == row.Hash))
                            throw new InvalidDataException("Seed history mismatch.");
                    }
                }
                foreach (var m in seedMode ? seeds : migrations)
                {
                    if (!seedMode && history.ContainsKey(m.Code))
                    {
                        Console.WriteLine($"{m.Code}: APPLIED");
                        continue;
                    }

                    Console.WriteLine($"{m.Code}: {(seedMode && history.ContainsKey(m.Code) ? "RECHECK" : "PENDING")}");
                    if (mode == "Plan")
                        continue;
                    var start = DateTimeOffset.UtcNow;
                    var sw = Stopwatch.StartNew();
                    await using var tx = await c.BeginTransactionAsync();
                    try
                    {
                        await c.ExecuteAsync(m.Sql, m.Code == "MI00020" ? new { environmentId } : null, transaction: tx, commandTimeout: 120);
                        if (seedMode && m.Code is ("SE00004" or "SE00005") && migrations.Any(item => item.Code == "MI00020"))
                        {
                            await RecordSeedAudit(c, tx, sql, m.Code, user);
                        }
                        if (!history.ContainsKey(m.Code))
                            await c.ExecuteAsync("""
                            INSERT INTO core.historico_script
                                (
                                 uuid, codigo_script, categoria, provedor, descricao, checksum, versao_aplicacao,
                                 iniciado_em_utc, finalizado_em_utc, duracao_ms, resultado, identidade_tecnica, correlacao_uuid
                             )
                            VALUES
                                (
                                 @id, @code, @category, @provider, @description, @hash, '0.1.0',
                                 @start, @end, @duration, 2, @user, @correlation
                             )
                            """, new { id = Guid.CreateVersion7(), category = seedMode ? 2 : 1, code = m.Code, provider, description = m.Description, hash = m.Hash, start, end = DateTimeOffset.UtcNow, duration = sw.ElapsedMilliseconds, user, correlation }, tx);
                    }
                    catch
                    {
                        await tx.RollbackAsync();
                        throw;
                    }

                    try
                    {
                        await tx.CommitAsync();
                    }
                    catch
                    {
                        throw new InvalidOperationException("Commit uncertain; inspect history before retry.");
                    }

                    Console.WriteLine($"{m.Code}: SUCCESS");
                }
            }
            finally
            {
                await c.ExecuteAsync(sql ? "EXEC sp_releaseapplock @Resource='DSF.DatabaseMigrator.v1',@LockOwner='Session';" : "SELECT pg_advisory_unlock(447710001::bigint)");
            }

            return 0;
        }
        catch (Exception e)
        {
            // Do not emit connection strings, SQL text or provider error messages.
            var diagnostic = e is SqlException se ? $"SQL error {se.Number}" : e is PostgresException pe ? $"PostgreSQL SQLSTATE {pe.SqlState}" : e is InvalidDataException or InvalidOperationException ? e.Message : e.GetType().Name;
            Console.Error.WriteLine($"FAIL {correlation}: {diagnostic}");
            return 1;
        }
    }

    static async Task AuditPool(DbConnection c, Guid environmentId)
    {
        async Task<string> Session()
        {
            if (await c.ExecuteScalarAsync<int>("SELECT COUNT(*) FROM core.identidade_ambiente WHERE id=1 AND uuid=@environmentId", new { environmentId }) != 1)
                throw new InvalidDataException("Persistent TEST environment identity mismatch.");
            if (c is SqlConnection sc)
                return sc.ClientConnectionId.ToString() + "/" + await c.ExecuteScalarAsync<int>("SELECT @@SPID");
            return await c.QuerySingleAsync<string>("SELECT pg_backend_pid()::text || '/' || backend_start::text FROM pg_stat_activity WHERE pid=pg_backend_pid()");
        }
        var first = await Session();
        var context = Guid.CreateVersion7();
        var id = Guid.CreateVersion7();
        var utc = DateTimeOffset.UtcNow;
        const string insert = """
            INSERT INTO auditoria.evento (uuid, correlacao_uuid, tipo_evento_id, origem, canal_acesso, operacao, resultado, ocorrido_em_utc)
            SELECT @id, @context, id, 4, 1, 'POOL_FIXTURE', 1, @utc FROM auditoria.tipo_evento
            WHERE codigo='DSF_ATUALIZACAO_PARAMETRO'
            """;
        await using (var tx = await c.BeginTransactionAsync())
        {
            await c.ExecuteAsync("INSERT INTO auditoria.contexto_transacao (correlacao_uuid) VALUES (@context)", new { context }, tx);
            await c.ExecuteAsync(insert, new { id, context, utc }, tx);
            if (await c.ExecuteScalarAsync<int>("SELECT COUNT(*) FROM auditoria.evento WHERE uuid=@id", new { id }, tx) != 1)
                throw new InvalidDataException("Expected one fixture event.");
            try
            {
                await c.ExecuteAsync("""
                    INSERT INTO auditoria.evento_detalhe (evento_id, campo, tipo_dado, valor_novo, valor_protegido, ordem)
                    SELECT id, 'fixture', 4, 'synthetic', @flag, 1 FROM auditoria.evento WHERE uuid=@id
                    """, new { id, flag = true }, tx);
                throw new InvalidDataException("Sensitive detail accepted.");
            }
            catch (SqlException e) when (e.Number == 547 && Regex.IsMatch(e.Message, """(["'])ck_evento_detalhe_protegido\1""")) { }
            catch (PostgresException e) when (e.SqlState == "23514" && e.ConstraintName == "ck_evento_detalhe_protegido") { }
            await tx.RollbackAsync();
        }
        await c.CloseAsync();
        await c.OpenAsync();
        if (await Session() != first) throw new InvalidDataException("Physical connection was not reused.");
        if (await c.ExecuteScalarAsync<int>("SELECT COUNT(*) FROM auditoria.contexto_transacao WHERE correlacao_uuid=@context", new { context }) != 0 ||
            await c.ExecuteScalarAsync<int>("SELECT COUNT(*) FROM auditoria.evento WHERE uuid=@id", new { id }) != 0)
            throw new InvalidDataException("Rollback residue.");
        await using var next = await c.BeginTransactionAsync();
        try
        {
            await c.ExecuteAsync(insert, new { id, context, utc }, next);
            throw new InvalidDataException("Context leaked across pool checkout.");
        }
        catch (SqlException e) when (e.Number == 51201 && e.Message.Contains("contexto_auditoria_invalido", StringComparison.Ordinal)) { }
        catch (PostgresException e) when (e.SqlState == "P0201" && e.MessageText == "contexto_auditoria_invalido") { }
        await next.RollbackAsync();
        Console.WriteLine("PASS physical reuse, sensitive detail, context isolation, rollback and residue checks.");
    }

    static async Task RecordSeedAudit(DbConnection connection, DbTransaction tx, bool sql, string code, string user)
    {
        const string findEvent = "SELECT id FROM auditoria.tipo_evento WHERE codigo = 'DSF_ATUALIZACAO_PARAMETRO' AND nivel_minimo = 3 AND ativo = ";
        var eventType = await connection.QuerySingleOrDefaultAsync<long?>(findEvent + (sql ? "1" : "TRUE"), transaction: tx);
        if (eventType is null)
        {
            throw new InvalidDataException("Native seed audit event missing.");
        }

        var context = Guid.CreateVersion7();
        await connection.ExecuteAsync(
            "INSERT INTO auditoria.contexto_transacao (correlacao_uuid) VALUES (@context)",
            new { context }, tx);
        await connection.ExecuteAsync("""
            INSERT INTO auditoria.evento (
                uuid, correlacao_uuid, tipo_evento_id, origem, canal_acesso, operacao,
                resultado, identidade_tecnica, ocorrido_em_utc
            )
            VALUES (@id, @context, @eventType, 3, 1, @code, 1, @user, @utc)
            """, new { id = Guid.CreateVersion7(), context, eventType, code, user, utc = DateTimeOffset.UtcNow }, tx);
    }

    public sealed class HistoryRow
    {
        public string Code { get; set; } = "";
        public string Hash { get; set; } = "";
        public string Provider { get; set; } = "";
    }
}
