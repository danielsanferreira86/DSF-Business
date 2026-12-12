using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using Microsoft.Data.SqlClient;

using Microsoft.Extensions.Options;

namespace DSF.Core.Infrastructure.Persistence.ConnectionStrings;

internal sealed class SqlServerConnectionStringFactory
    : IDatabaseConnectionStringFactory
{
    private readonly IOptions<EnvironmentOptions>? _environment;

    public SqlServerConnectionStringFactory(IOptions<EnvironmentOptions>? environment = null)
    {
        _environment = environment;
    }

    public DatabaseProvider Provider =>
        DatabaseProvider.SqlServer;

    public string CreateConnectionString(
        DatabaseOptions options,
        string password)
    {
        ArgumentNullException.ThrowIfNull(options);
        ArgumentException.ThrowIfNullOrWhiteSpace(password);

        if (options.Provider != Provider)
        {
            throw new ArgumentException(
                "Provedor incompatível com SQL Server.",
                nameof(options));
        }

        var builder = new SqlConnectionStringBuilder
        {
            DataSource = BuildDataSource(options),
            InitialCatalog = options.Name,

            UserID = options.Username,
            Password = password,

            IntegratedSecurity = false,
            PersistSecurityInfo = false,

            Encrypt = SqlConnectionEncryptOption.Mandatory,
            TrustServerCertificate = LocalDatabaseTlsPolicy.AllowsUnverifiedCertificate(
                _environment?.Value, options),

            Pooling = true,

            ConnectTimeout =
                options.Timeouts.ConnectionTimeoutSeconds,

            CommandTimeout =
                options.Timeouts.CommandTimeoutSeconds,

            ApplicationName = "DSF Business",

            MultipleActiveResultSets = false,
            ConnectRetryCount = 0
        };

        return builder.ConnectionString;
    }

    private static string BuildDataSource(
        DatabaseOptions options)
    {
        if (options.Port.HasValue)
        {
            return $"{options.Server},{options.Port.Value}";
        }

        return options.Server;
    }
}
