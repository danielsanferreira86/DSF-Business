using System.Data;
using System.Data.Common;
using DSF.Core.Application.Persistence.Abstractions;
using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Persistence.ConnectionStrings;
using DSF.Core.Infrastructure.Persistence.Providers;
using DSF.Core.Infrastructure.Persistence.Validation;
using DSF.Core.Infrastructure.Security.Credentials;
using Microsoft.Extensions.Options;

namespace DSF.Core.Infrastructure.Persistence.Connections;

internal sealed class DatabaseConnectionFactory
    : IDatabaseConnectionFactory
{
    private readonly DatabaseOptions _options;

    private readonly IDatabaseCredentialProvider
        _credentialProvider;

    private readonly IDatabaseProvider
        _databaseProvider;

    private readonly IDatabaseConnectionStringFactory
        _connectionStringFactory;

    private readonly IDatabaseEnvironmentValidator
        _environmentValidator;

    public DatabaseConnectionFactory(
        IOptions<DatabaseOptions> options,
        IDatabaseCredentialProvider credentialProvider,
        IEnumerable<IDatabaseProvider> databaseProviders,
        IEnumerable<IDatabaseConnectionStringFactory> connectionStringFactories,
        IDatabaseEnvironmentValidator environmentValidator)
    {
        ArgumentNullException.ThrowIfNull(options);
        ArgumentNullException.ThrowIfNull(credentialProvider);
        ArgumentNullException.ThrowIfNull(databaseProviders);
        ArgumentNullException.ThrowIfNull(connectionStringFactories);
        ArgumentNullException.ThrowIfNull(environmentValidator);

        _options = options.Value;

        _credentialProvider = credentialProvider;

        _environmentValidator = environmentValidator;

        _databaseProvider = databaseProviders.SingleOrDefault(
            provider => provider.Provider == _options.Provider)
            ?? throw new InvalidOperationException(
                "Provedor de banco de dados não registrado.");

        _connectionStringFactory = connectionStringFactories.SingleOrDefault(
            factory => factory.Provider == _options.Provider)
            ?? throw new InvalidOperationException(
                "Construtor de string de conexão não registrado.");
    }

    public async Task<DbConnection> OpenConnectionAsync(
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        var password = _credentialProvider.GetPassword();

        var connectionString =
            _connectionStringFactory.CreateConnectionString(
                _options,
                password);

        var connection =
            _databaseProvider.CreateConnection(
                connectionString);

        try
        {
            if (connection.State != ConnectionState.Closed)
            {
                throw new InvalidOperationException(
                    "O provedor deve retornar uma conexão fechada.");
            }

            await connection.OpenAsync(cancellationToken);

            await _environmentValidator.ValidateAsync(
                connection,
                _options,
                cancellationToken);

            cancellationToken.ThrowIfCancellationRequested();

            if (connection.State != ConnectionState.Open)
            {
                throw new InvalidOperationException(
                    "A conexão validada não está aberta.");
            }

            return connection;
        } catch
        {
            await connection.DisposeAsync();

            throw;
        }
    }
}
