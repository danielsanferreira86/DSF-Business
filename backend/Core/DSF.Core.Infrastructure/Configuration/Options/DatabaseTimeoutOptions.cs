namespace DSF.Core.Infrastructure.Configuration.Options;

public sealed class DatabaseTimeoutOptions
{
    public int ConnectionTimeoutSeconds { get; init; } = 15;

    public int CommandTimeoutSeconds { get; init; } = 30;
}
