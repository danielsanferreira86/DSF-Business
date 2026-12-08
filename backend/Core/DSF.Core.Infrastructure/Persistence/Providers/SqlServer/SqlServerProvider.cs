using System.Data.Common;
using DSF.Core.Domain.Enumerations;
using Microsoft.Data.SqlClient;

namespace DSF.Core.Infrastructure.Persistence.Providers.SqlServer;

internal sealed class SqlServerProvider : IDatabaseProvider
{
    public DatabaseProvider Provider =>
        DatabaseProvider.SqlServer;

    public DbConnection CreateConnection(
        string connectionString)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(
            connectionString);

        return new SqlConnection(connectionString);
    }
}
