using System.Data;
using System.Data.Common;
using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Persistence.Validation;

namespace DSF.Core.Infrastructure.Tests.Persistence.Fakes;

internal sealed class FakeDatabaseEnvironmentValidator
    : IDatabaseEnvironmentValidator
{
    public int ValidateCalls { get; private set; }

    public DbConnection? LastConnection { get; private set; }

    public DatabaseOptions? LastOptions { get; private set; }

    public ConnectionState? StateAtValidation
    {
        get;
        private set;
    }

    public CancellationToken LastCancellationToken
    {
        get;
        private set;
    }

    public Exception? ValidationException { get; set; }

    public Func<DbConnection, CancellationToken, Task>?
        OnValidateAsync
    { get; set; }

    public async Task ValidateAsync(
        DbConnection connection,
        DatabaseOptions options,
        CancellationToken cancellationToken = default)
    {
        ValidateCalls++;

        LastConnection = connection;
        LastOptions = options;
        StateAtValidation = connection.State;
        LastCancellationToken = cancellationToken;

        cancellationToken.ThrowIfCancellationRequested();

        if (ValidationException is not null)
        {
            throw ValidationException;
        }

        if (OnValidateAsync is not null)
        {
            await OnValidateAsync(
                connection,
                cancellationToken);
        }
    }
}
