using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using Npgsql;

using Microsoft.Extensions.Options;

namespace DSF.Core.Infrastructure.Persistence.ConnectionStrings;

internal sealed class PostgreSqlConnectionStringFactory
    : IDatabaseConnectionStringFactory
{
    private readonly IOptions<EnvironmentOptions>? _environment;

    public PostgreSqlConnectionStringFactory(IOptions<EnvironmentOptions>? environment = null)
    {
        _environment = environment;
    }

    public DatabaseProvider Provider =>
        DatabaseProvider.PostgreSql;

    public string CreateConnectionString(
        DatabaseOptions options,
        string password)
    {
        ArgumentNullException.ThrowIfNull(options);
        ArgumentException.ThrowIfNullOrWhiteSpace(password);

        if (options.Provider != Provider)
        {
            throw new ArgumentException(
                "Provedor incompatível com PostgreSQL.",
                nameof(options));
        }

        if (!options.Port.HasValue)
        {
            throw new ArgumentException(
                "A porta do PostgreSQL deve ser informada.",
                nameof(options));
        }

        var builder = new NpgsqlConnectionStringBuilder
        {
            Host = options.Server,
            Port = options.Port.Value,
            Database = options.Name,

            Username = options.Username,
            Password = password,

            PersistSecurityInfo = false,

            SslMode = LocalDatabaseTlsPolicy.AllowsUnverifiedCertificate(
                _environment?.Value, options) ? SslMode.Require : SslMode.VerifyFull,

            Pooling = true,

            Timeout =
                options.Timeouts.ConnectionTimeoutSeconds,

            CommandTimeout =
                options.Timeouts.CommandTimeoutSeconds,

            ApplicationName = "DSF Business",

            NoResetOnClose = false
        };

        return builder.ConnectionString;
    }
}
