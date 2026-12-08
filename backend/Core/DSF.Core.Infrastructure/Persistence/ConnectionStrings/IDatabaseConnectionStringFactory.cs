using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;

namespace DSF.Core.Infrastructure.Persistence.ConnectionStrings;

internal interface IDatabaseConnectionStringFactory
{
    DatabaseProvider Provider { get; }

    string CreateConnectionString(
        DatabaseOptions options,
        string password);
}
