using DSF.Core.Domain.Enumerations;

namespace DSF.Core.Infrastructure.Configuration.Options;

public sealed class DatabaseOptions
{
    public const string SectionName = "Database";

    public DatabaseProvider Provider { get; init; }

    public string Server { get; init; } = string.Empty;

    public int? Port { get; init; }

    public string Name { get; init; } = string.Empty;

    public string Username { get; init; } = string.Empty;

    public Guid ExpectedEnvironmentId { get; init; }

    public DatabaseTimeoutOptions Timeouts { get; init; } = new();
}
