using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Persistence.ConnectionStrings;

namespace DSF.Core.Infrastructure.Tests.Persistence.Fakes;

internal sealed class FakeConnectionStringFactory
    : IDatabaseConnectionStringFactory
{
    public DatabaseProvider Provider { get; }

    public int CreateCalls { get; private set; }

    public DatabaseOptions? LastOptions { get; private set; }

    public string? LastPassword { get; private set; }

    public string ConnectionString { get; set; }
        = "FakeConnectionString";

    public Exception? CreateException { get; set; }

    public FakeConnectionStringFactory(DatabaseProvider provider)
    {
        Provider = provider;
    }

    public string CreateConnectionString(
        DatabaseOptions options,
        string password)
    {
        CreateCalls++;

        LastOptions = options;
        LastPassword = password;

        if (CreateException is not null)
        {
            throw CreateException;
        }

        return ConnectionString;
    }
}
