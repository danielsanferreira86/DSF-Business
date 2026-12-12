using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;

namespace DSF.Core.Infrastructure.Persistence.ConnectionStrings;

internal static class LocalDatabaseTlsPolicy
{
    public static bool AllowsUnverifiedCertificate(
        EnvironmentOptions? environment, DatabaseOptions database)
    {
        if (environment is null || !environment.Enabled ||
            environment.Name is not (EnvironmentOptions.Development or EnvironmentOptions.Test))
        {
            return false;
        }

        return database.Provider switch
        {
            DatabaseProvider.SqlServer =>
                database.Port is null &&
                string.Equals(database.Server, @".\SQLEXPRESS", StringComparison.OrdinalIgnoreCase),
            DatabaseProvider.PostgreSql =>
                database.Port == 5432 &&
                string.Equals(database.Server, "localhost", StringComparison.OrdinalIgnoreCase),
            _ => false
        };
    }
}
