using System.Data.Common;
using DSF.Core.Infrastructure.Configuration.Options;

namespace DSF.Core.Infrastructure.Persistence.Validation;

internal interface IDatabaseEnvironmentIdentityReader
{
    Task<IReadOnlyList<DatabaseEnvironmentIdentity>> ReadAsync(
        DbConnection connection,
        DatabaseOptions options,
        CancellationToken cancellationToken = default);
}
