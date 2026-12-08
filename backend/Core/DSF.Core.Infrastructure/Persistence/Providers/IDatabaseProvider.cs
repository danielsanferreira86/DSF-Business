using System.Data.Common;
using DSF.Core.Domain.Enumerations;

namespace DSF.Core.Infrastructure.Persistence.Providers;

internal interface IDatabaseProvider
{
    DatabaseProvider Provider { get; }

    DbConnection CreateConnection(
        string connectionString);
}
