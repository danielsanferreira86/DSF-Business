using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using Npgsql;

namespace DSF.Core.Infrastructure.Persistence.ConnectionStrings;

internal sealed class PostgreSqlConnectionStringFactory
    : IDatabaseConnectionStringFactory
{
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

            SslMode = SslMode.VerifyFull,

            Pooling = true,

            Timeout =
                options.Timeouts.ConnectionTimeoutSeconds,

            CommandTimeout =
                options.Timeouts.CommandTimeoutSeconds,

            ApplicationName = "DSF Business",

            Multiplexing = false,
            NoResetOnClose = false
        };

        return builder.ConnectionString;
    }
}
