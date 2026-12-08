using DSF.Core.Application.Persistence.Abstractions;

namespace DSF.Core.Infrastructure.Persistence.Validation;

public sealed class DatabaseStartupValidator
{
    private readonly IDatabaseConnectionFactory
        _connectionFactory;

    public DatabaseStartupValidator(
        IDatabaseConnectionFactory connectionFactory)
    {
        ArgumentNullException.ThrowIfNull(connectionFactory);

        _connectionFactory = connectionFactory;
    }

    public async Task ValidateAsync(
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        await using var connection =
            await _connectionFactory.OpenConnectionAsync(
                cancellationToken);

        cancellationToken.ThrowIfCancellationRequested();
    }
}
