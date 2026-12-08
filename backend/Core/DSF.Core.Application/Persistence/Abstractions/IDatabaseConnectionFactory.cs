using System.Data.Common;

namespace DSF.Core.Application.Persistence.Abstractions;

public interface IDatabaseConnectionFactory
{
    Task<DbConnection> OpenConnectionAsync(
        CancellationToken cancellationToken = default);
}
