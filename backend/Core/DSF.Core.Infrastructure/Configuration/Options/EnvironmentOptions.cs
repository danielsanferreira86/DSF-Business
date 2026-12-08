namespace DSF.Core.Infrastructure.Configuration.Options;

public sealed class EnvironmentOptions
{
    public const string SectionName = "Environment";

    public const string Development = "Development";

    public const string Test = "Test";

    public const string Staging = "Staging";

    public const string Production = "Production";

    public string Name { get; init; } = string.Empty;

    public bool Enabled { get; init; }
}
