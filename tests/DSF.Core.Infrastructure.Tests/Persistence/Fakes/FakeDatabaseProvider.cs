using System.Data.Common;
using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Persistence.Providers;

namespace DSF.Core.Infrastructure.Tests.Persistence.Fakes;

internal sealed class FakeDatabaseProvider : IDatabaseProvider
{
    public DatabaseProvider Provider { get; }

    public int CreateCalls { get; private set; }

    public string? LastConnectionString { get; private set; }

    public Exception? CreateException { get; set; }

    public Func<DbConnection> ConnectionFactory { get; set; }
        = () => new FakeDbConnection();

    public FakeDatabaseProvider(DatabaseProvider provider)
    {
        Provider = provider;
    }

    public DbConnection CreateConnection(string connectionString)
    {
        CreateCalls++;

        LastConnectionString = connectionString;

        if (CreateException is not null)
        {
            throw CreateException;
        }

        return ConnectionFactory();
    }
}
