using DSF.Core.Application.Persistence.Abstractions;
using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.DependencyInjection;
using DSF.Core.Infrastructure.Persistence.Connections;
using DSF.Core.Infrastructure.Persistence.ConnectionStrings;
using DSF.Core.Infrastructure.Persistence.Providers;
using DSF.Core.Infrastructure.Persistence.Providers.SqlServer;
using DSF.Core.Infrastructure.Persistence.Providers.PostgreSql;
using DSF.Core.Infrastructure.Persistence.Validation;
using DSF.Core.Infrastructure.Security.Credentials;
using DSF.Core.Infrastructure.Tests.Persistence.Fakes;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.Persistence.DependencyInjection;

public sealed class PersistenceDependencyInjectionTests
{
    // DI01 - Registro dos provedores

    [Fact]
    public void AddCoreInfrastructure_DeveRegistrarDoisProvedores()
    {
        using var provider = CreateServiceProvider();

        var providers = provider
            .GetServices<IDatabaseProvider>()
            .ToArray();

        Assert.Equal(2, providers.Length);

        Assert.Contains(
            providers,
            item => item is SqlServerProvider &&
                    item.Provider == DatabaseProvider.SqlServer);

        Assert.Contains(
            providers,
            item => item is PostgreSqlProvider &&
                    item.Provider == DatabaseProvider.PostgreSql);
    }

    // DI02 - Registro das fabricas de strings

    [Fact]
    public void AddCoreInfrastructure_DeveRegistrarDuasStringFactories()
    {
        using var provider = CreateServiceProvider();

        var factories = provider
            .GetServices<IDatabaseConnectionStringFactory>()
            .ToArray();

        Assert.Equal(2, factories.Length);

        Assert.Contains(
            factories,
            item => item is SqlServerConnectionStringFactory &&
                    item.Provider == DatabaseProvider.SqlServer);

        Assert.Contains(
            factories,
            item => item is PostgreSqlConnectionStringFactory &&
                    item.Provider == DatabaseProvider.PostgreSql);
    }

    // DI03 - Registro do IdentityReader

    [Fact]
    public void AddCoreInfrastructure_DeveRegistrarIdentityReader()
    {
        using var provider = CreateServiceProvider();

        var reader = provider.GetRequiredService<
            IDatabaseEnvironmentIdentityReader>();

        Assert.IsType<DatabaseEnvironmentIdentityReader>(reader);
    }

    // DI04 - Registro do EnvironmentValidator

    [Fact]
    public void AddCoreInfrastructure_DeveRegistrarEnvironmentValidator()
    {
        using var provider = CreateServiceProvider();

        var validator = provider.GetRequiredService<
            IDatabaseEnvironmentValidator>();

        Assert.IsType<DatabaseEnvironmentValidator>(validator);
    }

    // DI05 - Registro da ConnectionFactory

    [Fact]
    public void AddCoreInfrastructure_DeveRegistrarConnectionFactory()
    {
        using var provider = CreateServiceProvider();

        var factory = provider.GetRequiredService<
            IDatabaseConnectionFactory>();

        Assert.IsType<DatabaseConnectionFactory>(factory);
    }

    // DI06 - Registro do StartupValidator

    [Fact]
    public void AddCoreInfrastructure_DeveRegistrarStartupValidator()
    {
        using var provider = CreateServiceProvider();

        var validator = provider.GetRequiredService<
            DatabaseStartupValidator>();

        Assert.NotNull(validator);
    }

    // DI07 - Ciclo de vida Singleton

    [Fact]
    public void AddCoreInfrastructure_DevePreservarSingletons()
    {
        using var provider = CreateServiceProvider();

        using var firstScope = provider.CreateScope();
        using var secondScope = provider.CreateScope();

        var first = firstScope.ServiceProvider;
        var second = secondScope.ServiceProvider;

        AssertSameService<IDatabaseEnvironmentIdentityReader>(
            first,
            second);

        AssertSameService<IDatabaseEnvironmentValidator>(
            first,
            second);

        AssertSameService<IDatabaseConnectionFactory>(
            first,
            second);

        AssertSameService<DatabaseStartupValidator>(
            first,
            second);

        var firstProviders = first
            .GetServices<IDatabaseProvider>()
            .ToArray();

        var secondProviders = second
            .GetServices<IDatabaseProvider>()
            .ToArray();

        foreach (var databaseProvider in firstProviders)
        {
            var corresponding = Assert.Single(
                secondProviders,
                item => item.Provider == databaseProvider.Provider);

            Assert.Same(databaseProvider, corresponding);
        }

        var firstFactories = first
            .GetServices<IDatabaseConnectionStringFactory>()
            .ToArray();

        var secondFactories = second
            .GetServices<IDatabaseConnectionStringFactory>()
            .ToArray();

        foreach (var factory in firstFactories)
        {
            var corresponding = Assert.Single(
                secondFactories,
                item => item.Provider == factory.Provider);

            Assert.Same(factory, corresponding);
        }
    }

    // DI08 - Idempotencia dos registros

    [Fact]
    public void AddCoreInfrastructure_NaoDeveDuplicarRegistros()
    {
        var configuration = CreateConfiguration();

        var services = new ServiceCollection();

        services.AddCoreInfrastructure(configuration);
        services.AddCoreInfrastructure(configuration);

        Assert.Equal(
            2,
            services.Count(item =>
                item.ServiceType == typeof(IDatabaseProvider)));

        Assert.Equal(
            2,
            services.Count(item =>
                item.ServiceType ==
                    typeof(IDatabaseConnectionStringFactory)));

        AssertSingleRegistration<
            IDatabaseEnvironmentIdentityReader>(services);

        AssertSingleRegistration<
            IDatabaseEnvironmentValidator>(services);

        AssertSingleRegistration<
            IDatabaseConnectionFactory>(services);

        AssertSingleRegistration<
            DatabaseStartupValidator>(services);
    }

    // DI09 - Resolucao sem solicitar credenciais ou abrir conexoes

    [Fact]
    public void AddCoreInfrastructure_DeveResolverSemSolicitarCredenciais()
    {
        var credentialProvider =
            new FakeDatabaseCredentialProvider
            {
                CredentialException =
                    new InvalidOperationException(
                        "A resolucao nao deve solicitar credenciais.")
            };

        var services = CreateServiceCollection();

        services.RemoveAll<IDatabaseCredentialProvider>();

        services.AddSingleton<IDatabaseCredentialProvider>(
            credentialProvider);

        using var provider = services.BuildServiceProvider(
            new ServiceProviderOptions
            {
                ValidateOnBuild = true,
                ValidateScopes = true
            });

        var factory = provider.GetRequiredService<
            IDatabaseConnectionFactory>();

        var validator = provider.GetRequiredService<
            DatabaseStartupValidator>();

        Assert.NotNull(factory);
        Assert.NotNull(validator);

        Assert.Equal(
            0,
            credentialProvider.GetPasswordCalls);
    }

    private static IServiceCollection CreateServiceCollection()
    {
        var configuration = CreateConfiguration();

        var services = new ServiceCollection();

        services.AddSingleton<IConfiguration>(configuration);

        services.AddCoreInfrastructure(configuration);

        return services;
    }

    private static ServiceProvider CreateServiceProvider()
    {
        var services = CreateServiceCollection();

        return services.BuildServiceProvider(
            new ServiceProviderOptions
            {
                ValidateOnBuild = true,
                ValidateScopes = true
            });
    }

    private static IConfiguration CreateConfiguration()
    {
        var values = new Dictionary<string, string?>
        {
            ["Environment:Name"] = "Test",
            ["Environment:Enabled"] = "true",

            ["Database:Provider"] = "SqlServer",
            ["Database:Server"] = @".\SQLEXPRESS",
            ["Database:Name"] = "dsf_business_test",
            ["Database:Username"] = "dsf_test_app",

            ["Database:ExpectedEnvironmentId"] =
                Guid.NewGuid().ToString(),

            ["Database:Timeouts:ConnectionTimeoutSeconds"] =
                "15",

            ["Database:Timeouts:CommandTimeoutSeconds"] =
                "30"
        };

        return new ConfigurationBuilder()
            .AddInMemoryCollection(values)
            .Build();
    }

    private static void AssertSameService<TService>(
    IServiceProvider first,
    IServiceProvider second)
    where TService : class
    {
        Assert.Same(
            first.GetRequiredService<TService>(),
            second.GetRequiredService<TService>());
    }

    private static void AssertSingleRegistration<TService>(
        IServiceCollection services)
    {
        var descriptor = Assert.Single(
            services,
            item => item.ServiceType == typeof(TService));

        Assert.Equal(
            ServiceLifetime.Singleton,
            descriptor.Lifetime);
    }
}
