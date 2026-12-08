using System.Data.Common;
using DSF.Core.Infrastructure.Configuration.Options;

namespace DSF.Core.Infrastructure.Persistence.Validation;

internal interface IDatabaseEnvironmentValidator
{
    Task ValidateAsync(
        DbConnection connection,
        DatabaseOptions options,
        CancellationToken cancellationToken = default);
}
