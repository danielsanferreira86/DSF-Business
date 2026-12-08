using System.Data;
using System.Data.Common;
using DSF.Core.Application.Persistence.Abstractions;

namespace DSF.Core.Infrastructure.Tests.Persistence.Fakes;

internal sealed class FakeDatabaseConnectionFactory
    : IDatabaseConnectionFactory
{
    public int OpenCalls { get; private set; }

    public CancellationToken LastCancellationToken
    {
        get;
        private set;
    }

    public DbConnection? LastConnection { get; private set; }

    public Exception? OpenException { get; set; }

    public Func<CancellationToken, Task<DbConnection>>?
        OnOpenConnectionAsync
    { get; set; }

    public async Task<DbConnection> OpenConnectionAsync(
        CancellationToken cancellationToken = default)
    {
        OpenCalls++;

        LastCancellationToken = cancellationToken;

        cancellationToken.ThrowIfCancellationRequested();

        if (OpenException is not null)
        {
            throw OpenException;
        }

        if (OnOpenConnectionAsync is not null)
        {
            LastConnection =
                await OnOpenConnectionAsync(cancellationToken);

            return LastConnection;
        }

        var connection = new FakeDbConnection();

        connection.SetState(ConnectionState.Open);

        LastConnection = connection;

        return connection;
    }
}
