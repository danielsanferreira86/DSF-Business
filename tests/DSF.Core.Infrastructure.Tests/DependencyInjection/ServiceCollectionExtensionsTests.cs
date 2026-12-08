using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Configuration.Validation;
using DSF.Core.Infrastructure.Configuration.Validators;
using DSF.Core.Infrastructure.DependencyInjection;
using DSF.Core.Infrastructure.Security.Credentials;
using DSF.Core.Infrastructure.Tests.Support;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.DependencyInjection;

public sealed class ServiceCollectionExtensionsTests
{
    private static ServiceCollection CreateServices()
    {
        var configuration = TestConfiguration.Build(
            TestConfiguration.CreateValues());

        var services = new ServiceCollection();

        services.AddSingleton<IConfiguration>(
            configuration);

        services.AddCoreInfrastructure(configuration);

        return services;
    }

    private static ServiceProvider Build(
        IServiceCollection services)
    {
        return services.BuildServiceProvider(
            new ServiceProviderOptions
            {
                ValidateScopes = true,
                ValidateOnBuild = true
            });
    }

    [Fact]
    public void Container_ShouldBuildSuccessfully()
    {
        using var provider = Build(CreateServices());

        Assert.NotNull(provider);
    }

    [Fact]
    public void DatabaseOptions_ShouldBindCorrectly()
    {
        using var provider = Build(CreateServices());

        var options = provider.GetRequiredService<
            IOptions<DatabaseOptions>>().Value;

        Assert.Equal(
            DatabaseProvider.SqlServer,
            options.Provider);

        Assert.Equal(@".\SQLEXPRESS", options.Server);
        Assert.Equal("dsf_business_dev", options.Name);
        Assert.Equal("dsf_dev_app", options.Username);
        Assert.Null(options.Port);

        Assert.Equal(
            15,
            options.Timeouts.ConnectionTimeoutSeconds);

        Assert.Equal(
            30,
            options.Timeouts.CommandTimeoutSeconds);

        Assert.NotEqual(
            Guid.Empty,
            options.ExpectedEnvironmentId);
    }

    [Fact]
    public void EnvironmentOptions_ShouldBindCorrectly()
    {
        using var provider = Build(CreateServices());

        var options = provider.GetRequiredService<
            IOptions<EnvironmentOptions>>().Value;

        Assert.Equal("Development", options.Name);
        Assert.True(options.Enabled);
    }

    [Fact]
    public void DatabaseValidator_ShouldBeRegistered()
    {
        using var provider = Build(CreateServices());

        var validators = provider.GetServices<
            IValidateOptions<DatabaseOptions>>();

        Assert.Single(
            validators.OfType<DatabaseOptionsValidator>());
    }

    [Fact]
    public void EnvironmentValidator_ShouldBeRegistered()
    {
        using var provider = Build(CreateServices());

        var validators = provider.GetServices<
            IValidateOptions<EnvironmentOptions>>();

        Assert.Single(
            validators.OfType<EnvironmentOptionsValidator>());
    }

    [Fact]
    public void CredentialProvider_ShouldBeSingleton()
    {
        using var provider = Build(CreateServices());

        var first = provider.GetRequiredService<
            IDatabaseCredentialProvider>();

        using var scope = provider.CreateScope();

        var second = scope.ServiceProvider
            .GetRequiredService<IDatabaseCredentialProvider>();

        Assert.IsType<
            EnvironmentDatabaseCredentialProvider>(first);

        Assert.Same(first, second);
    }

    [Fact]
    public void StartupValidator_ShouldBeSingleton()
    {
        using var provider = Build(CreateServices());

        var first = provider.GetRequiredService<
            StartupConfigurationValidator>();

        using var scope = provider.CreateScope();

        var second = scope.ServiceProvider
            .GetRequiredService<StartupConfigurationValidator>();

        Assert.Same(first, second);
    }

    [Fact]
    public void ExistingCredentialProvider_ShouldBePreserved()
    {
        var configuration = TestConfiguration.Build(
            TestConfiguration.CreateValues());

        var services = new ServiceCollection();

        var credential =
            new FakeDatabaseCredentialProvider();

        services.AddSingleton<IConfiguration>(
            configuration);

        services.AddSingleton<IDatabaseCredentialProvider>(
            credential);

        services.AddCoreInfrastructure(configuration);

        using var provider = Build(services);

        Assert.Same(
            credential,
            provider.GetRequiredService<
                IDatabaseCredentialProvider>());

        Assert.Equal(0, credential.Calls);
    }

    [Fact]
    public void RepeatedRegistration_ShouldNotDuplicateValidators()
    {
        var configuration = TestConfiguration.Build(
            TestConfiguration.CreateValues());

        var services = new ServiceCollection();

        services.AddSingleton<IConfiguration>(
            configuration);

        services.AddCoreInfrastructure(configuration);
        services.AddCoreInfrastructure(configuration);

        using var provider = Build(services);

        Assert.Single(
            provider.GetServices<
                IValidateOptions<DatabaseOptions>>()
                .OfType<DatabaseOptionsValidator>());

        Assert.Single(
            provider.GetServices<
                IValidateOptions<EnvironmentOptions>>()
                .OfType<EnvironmentOptionsValidator>());

        Assert.Single(
            provider.GetServices<
                IDatabaseCredentialProvider>());
    }
}
