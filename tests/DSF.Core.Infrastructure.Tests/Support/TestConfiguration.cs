using Microsoft.Extensions.Configuration;

namespace DSF.Core.Infrastructure.Tests.Support;

internal static class TestConfiguration
{
    public static Dictionary<string, string?> CreateValues(
        string environment = "Development",
        string provider = "SqlServer")
    {
        var suffix = environment == "Test"
            ? "test"
            : "dev";

        return new Dictionary<string, string?>
        {
            ["Environment:Name"] = environment,
            ["Environment:Enabled"] = "true",

            ["Database:Provider"] = provider,

            ["Database:Server"] =
                provider == "PostgreSql"
                    ? "localhost"
                    : @".\SQLEXPRESS",

            ["Database:Port"] =
                provider == "PostgreSql"
                    ? "5432"
                    : null,

            ["Database:Name"] =
                $"dsf_business_{suffix}",

            ["Database:Username"] =
                $"dsf_{suffix}_app",

            ["Database:ExpectedEnvironmentId"] =
                "11111111-1111-4111-8111-111111111111",

            ["Database:Timeouts:ConnectionTimeoutSeconds"] =
                "15",

            ["Database:Timeouts:CommandTimeoutSeconds"] =
                "30"
        };
    }

    public static IConfiguration Build(
        Dictionary<string, string?> values)
    {
        return new ConfigurationBuilder()
            .AddInMemoryCollection(values)
            .Build();
    }
}
