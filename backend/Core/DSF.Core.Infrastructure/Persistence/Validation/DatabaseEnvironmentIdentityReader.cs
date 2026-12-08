using System.Data.Common;
using Dapper;
using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using Microsoft.Data.SqlClient;
using Npgsql;

namespace DSF.Core.Infrastructure.Persistence.Validation;

internal sealed class DatabaseEnvironmentIdentityReader
    : IDatabaseEnvironmentIdentityReader
{
    private const string SqlServerIdentityQuery =
        """
        SELECT TOP (2)
            id AS Id,
            uuid AS Uuid,
            DB_NAME() AS Banco,
            ORIGINAL_LOGIN() AS IdentidadeAutenticada,
            SUSER_SNAME() AS IdentidadeEfetiva
        FROM
            core.identidade_ambiente;
        """;

    private const string PostgreSqlIdentityQuery =
        """
        SELECT
            id AS Id,
            uuid AS Uuid,
            CAST(current_database() AS TEXT) AS Banco,
            CAST(session_user AS TEXT) AS IdentidadeAutenticada,
            CAST(current_user AS TEXT) AS IdentidadeEfetiva
        FROM
            core.identidade_ambiente
        LIMIT 2;
        """;

    public async Task<IReadOnlyList<DatabaseEnvironmentIdentity>> ReadAsync(
        DbConnection connection,
        DatabaseOptions options,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(connection);
        ArgumentNullException.ThrowIfNull(options);

        cancellationToken.ThrowIfCancellationRequested();

        var query = ResolveIdentityQuery(
            connection,
            options.Provider);

        var command = new CommandDefinition(
            commandText: query,
            commandTimeout: options.Timeouts.CommandTimeoutSeconds,
            cancellationToken: cancellationToken);

        var identities =
            await connection.QueryAsync<DatabaseEnvironmentIdentity>(
                command);

        return identities.ToArray();
    }

    private static string ResolveIdentityQuery(
        DbConnection connection,
        DatabaseProvider provider)
    {
        return provider switch
        {
            DatabaseProvider.SqlServer
                when connection is SqlConnection
                => SqlServerIdentityQuery,

            DatabaseProvider.PostgreSql
                when connection is NpgsqlConnection
                => PostgreSqlIdentityQuery,

            _ => throw new DatabaseEnvironmentException(
                "DBENV002",
                "O provedor da conexão não corresponde ao ambiente configurado.")
        };
    }
}
