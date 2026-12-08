using System.Data.Common;
using DSF.Core.Domain.Enumerations;
using Npgsql;

namespace DSF.Core.Infrastructure.Persistence.Providers.PostgreSql;

internal sealed class PostgreSqlProvider : IDatabaseProvider
{
    public DatabaseProvider Provider =>
        DatabaseProvider.PostgreSql;

    public DbConnection CreateConnection(
        string connectionString)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(
            connectionString);

        return new NpgsqlConnection(connectionString);
    }
}
