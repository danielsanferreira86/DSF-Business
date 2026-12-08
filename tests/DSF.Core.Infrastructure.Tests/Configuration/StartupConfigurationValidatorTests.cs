using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Configuration.Validation;
using DSF.Core.Infrastructure.DependencyInjection;
using DSF.Core.Infrastructure.Security.Credentials;
using DSF.Core.Infrastructure.Tests.Support;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.Configuration;

public sealed class StartupConfigurationValidatorTests
{
    private static ServiceProvider CreateProvider(
        Dictionary<string, string?> values,
        FakeDatabaseCredentialProvider credential)
    {
        var configuration =
            TestConfiguration.Build(values);

        var services = new ServiceCollection();

        services.AddSingleton<IConfiguration>(
            configuration);

        services.AddSingleton<IDatabaseCredentialProvider>(
            credential);

        services.AddCoreInfrastructure(configuration);

        return services.BuildServiceProvider(
            new ServiceProviderOptions
            {
                ValidateScopes = true,
                ValidateOnBuild = true
            });
    }

    [Theory]
    [InlineData("SqlServer")]
    [InlineData("PostgreSql")]
    public void DisabledEnvironment_ShouldRemainPrimaryWhenDatabaseOptionsAreAlsoInvalid(string provider)
    {
        var values = TestConfiguration.CreateValues("Development", provider);
        values["Environment:Enabled"] = "false";
        values["Database:ExpectedEnvironmentId"] = Guid.Empty.ToString();
        var credential = new FakeDatabaseCredentialProvider();
        using var services = CreateProvider(values, credential);
        var validator = services.GetRequiredService<StartupConfigurationValidator>();

        var rejection = Assert.Throws<OptionsValidationException>(() => validator.Validate("Development"));

        Assert.Equal(typeof(EnvironmentOptions), rejection.OptionsType);
        Assert.Equal("O ambiente não está explicitamente habilitado.", Assert.Single(rejection.Failures));
        Assert.Equal(0, credential.Calls);
    }

    [Theory]
    [InlineData("Development", "SqlServer")]
    [InlineData("Development", "PostgreSql")]
    [InlineData("Test", "SqlServer")]
    [InlineData("Test", "PostgreSql")]
    public void ValidConfiguration_ShouldSucceed(
        string environment,
        string provider)
    {
        var values = TestConfiguration.CreateValues(
            environment,
            provider);

        var credential =
            new FakeDatabaseCredentialProvider();

        using var services =
            CreateProvider(values, credential);

        var validator = services.GetRequiredService<
            StartupConfigurationValidator>();

        validator.Validate(environment);

        Assert.Equal(1, credential.Calls);
    }

    [Theory]
    [InlineData("Staging")]
    [InlineData("Production")]
    [InlineData("Unknown")]
    [InlineData("development")]
    public void UnauthorizedHost_ShouldFail(
        string environment)
    {
        var values = TestConfiguration.CreateValues(
            environment);

        var credential =
            new FakeDatabaseCredentialProvider();

        using var services =
            CreateProvider(values, credential);

        var validator = services.GetRequiredService<
            StartupConfigurationValidator>();

        var exception =
            Assert.Throws<StartupValidationException>(
                () => validator.Validate(environment));

        Assert.Equal(
            "Ambiente de execução não autorizado.",
            exception.Message);

        Assert.Equal(0, credential.Calls);
    }

    [Theory]
    [InlineData("Environment:Name", "Test")]
    [InlineData("Database:Provider", "0")]
    [InlineData("Database:Provider", "1")]
    [InlineData("Database:Provider", "2")]
    [InlineData("Database:Provider", "sqlserver")]
    [InlineData("Database:Provider", "MySql")]
    [InlineData("Database:Name", "dsf_business_test")]
    [InlineData("Database:Name", "dsf_business")]
    [InlineData("Database:Username", "dsf_test_app")]
    [InlineData("Database:Username", "dsf_dev_migrator")]
    [InlineData("Database:Username", "sa")]
    [InlineData("Database:Server", "remote-server")]
    [InlineData("Database:Port", "1433")]
    public void InvalidStartupPolicy_ShouldFail(
        string key,
        string value)
    {
        var values = TestConfiguration.CreateValues();

        values[key] = value;

        var credential =
            new FakeDatabaseCredentialProvider();

        using var services =
            CreateProvider(values, credential);

        var validator = services.GetRequiredService<
            StartupConfigurationValidator>();

        Assert.Throws<StartupValidationException>(
            () => validator.Validate("Development"));

        Assert.Equal(0, credential.Calls);
    }

    [Theory]
    [InlineData("Database:Server", "remote-server")]
    [InlineData("Database:Port", "5433")]
    public void InvalidPostgreSqlEndpoint_ShouldFail(
        string key,
        string value)
    {
        var values = TestConfiguration.CreateValues(
            provider: "PostgreSql");

        values[key] = value;

        var credential =
            new FakeDatabaseCredentialProvider();

        using var services =
            CreateProvider(values, credential);

        var validator = services.GetRequiredService<
            StartupConfigurationValidator>();

        Assert.Throws<StartupValidationException>(
            () => validator.Validate("Development"));

        Assert.Equal(0, credential.Calls);
    }

    [Theory]
    [InlineData("Environment:Enabled", "false")]
    [InlineData(
        "Database:ExpectedEnvironmentId",
        "00000000-0000-0000-0000-000000000000")]
    [InlineData(
        "Database:Timeouts:ConnectionTimeoutSeconds",
        "0")]
    [InlineData(
        "Database:Timeouts:CommandTimeoutSeconds",
        "601")]
    public void InvalidOptions_ShouldFail(
        string key,
        string value)
    {
        var values = TestConfiguration.CreateValues();

        values[key] = value;

        var credential =
            new FakeDatabaseCredentialProvider();

        using var services =
            CreateProvider(values, credential);

        var validator = services.GetRequiredService<
            StartupConfigurationValidator>();

        Assert.Throws<OptionsValidationException>(
            () => validator.Validate("Development"));

        Assert.Equal(0, credential.Calls);
    }

    [Theory]
    [InlineData("")]
    [InlineData(" ")]
    public void EmptyCredential_ShouldFail(
        string password)
    {
        var values = TestConfiguration.CreateValues();

        var credential =
            new FakeDatabaseCredentialProvider(password);

        using var services =
            CreateProvider(values, credential);

        var validator = services.GetRequiredService<
            StartupConfigurationValidator>();

        var exception =
            Assert.Throws<StartupValidationException>(
                () => validator.Validate("Development"));

        Assert.Equal(
            "A credencial de persistência não está disponível.",
            exception.Message);

        Assert.Equal(1, credential.Calls);
    }
}
