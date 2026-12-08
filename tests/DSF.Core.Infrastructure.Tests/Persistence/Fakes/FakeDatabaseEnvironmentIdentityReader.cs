using System.Data.Common;
using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Persistence.Validation;

namespace DSF.Core.Infrastructure.Tests.Persistence.Fakes;

internal sealed class FakeDatabaseEnvironmentIdentityReader
    : IDatabaseEnvironmentIdentityReader
{
    public int ReadCalls { get; private set; }

    public DbConnection? LastConnection { get; private set; }

    public DatabaseOptions? LastOptions { get; private set; }

    public CancellationToken LastCancellationToken
    {
        get;
        private set;
    }

    public IReadOnlyList<DatabaseEnvironmentIdentity> Identities
    {
        get;
        set;
    } = [];

    public Exception? ReadException { get; set; }

    public Func<CancellationToken, Task>? OnReadAsync { get; set; }

    public async Task<IReadOnlyList<DatabaseEnvironmentIdentity>> ReadAsync(
        DbConnection connection,
        DatabaseOptions options,
        CancellationToken cancellationToken = default)
    {
        ReadCalls++;

        LastConnection = connection;
        LastOptions = options;
        LastCancellationToken = cancellationToken;

        cancellationToken.ThrowIfCancellationRequested();

        if (ReadException is not null)
        {
            throw ReadException;
        }

        if (OnReadAsync is not null)
        {
            await OnReadAsync(cancellationToken);
        }

        return Identities;
    }
}
