using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Configuration.Validation;
using DSF.Core.Infrastructure.Configuration.Validators;
using DSF.Core.Infrastructure.Security.Credentials;
using DSF.Core.Application.Persistence.Abstractions;
using DSF.Core.Infrastructure.Persistence.Connections;
using DSF.Core.Infrastructure.Persistence.ConnectionStrings;
using DSF.Core.Infrastructure.Persistence.Providers;
using DSF.Core.Infrastructure.Persistence.Providers.SqlServer;
using DSF.Core.Infrastructure.Persistence.Providers.PostgreSql;
using DSF.Core.Infrastructure.Persistence.Validation;
using DSF.Core.Application.Security.Abstractions;
using DSF.Core.Infrastructure.Security.Passwords;
using DSF.Core.Infrastructure.Security.Repositories;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Options;

namespace DSF.Core.Infrastructure.DependencyInjection;

public static class ServiceCollectionExtensions
{
    public static IServiceCollection AddCoreInfrastructure(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        ArgumentNullException.ThrowIfNull(services);
        ArgumentNullException.ThrowIfNull(configuration);

        AddConfigurationOptions(services, configuration);

        AddConfigurationValidators(services);

        AddCredentialProviders(services);

        AddStartupValidation(services);

        // Provedores de banco de dados.

        services.TryAddEnumerable(
            ServiceDescriptor.Singleton<
                IDatabaseProvider,
                SqlServerProvider>());

        services.TryAddEnumerable(
            ServiceDescriptor.Singleton<
                IDatabaseProvider,
                PostgreSqlProvider>());

        // Construtores de strings de conexão.

        services.TryAddEnumerable(
            ServiceDescriptor.Singleton<
                IDatabaseConnectionStringFactory,
                SqlServerConnectionStringFactory>());

        services.TryAddEnumerable(
            ServiceDescriptor.Singleton<
                IDatabaseConnectionStringFactory,
                PostgreSqlConnectionStringFactory>());

        // Validação da identidade persistente.

        services.TryAddSingleton<
            IDatabaseEnvironmentIdentityReader,
            DatabaseEnvironmentIdentityReader>();

        services.TryAddSingleton<
            IDatabaseEnvironmentValidator,
            DatabaseEnvironmentValidator>();

        // Fábrica central de conexões.

        services.TryAddSingleton<
            IDatabaseConnectionFactory,
            DatabaseConnectionFactory>();

        // Validação inicial da persistência.

        services.TryAddSingleton<DatabaseStartupValidator>();

        // Servicos criptograficos.

        services.TryAddSingleton<
            IPasswordHasher,
            Argon2idPasswordHasher>();

        // Repositorios de seguranca.

        services.TryAddSingleton<
            IImplantadorRepository,
            ImplantadorRepository>();

        return services;
    }

    private static void AddConfigurationOptions(
        IServiceCollection services,
        IConfiguration configuration)
    {
        services.AddOptions<DatabaseOptions>()
            .Bind(configuration.GetSection(
                DatabaseOptions.SectionName))
            .ValidateOnStart();

        services.AddOptions<EnvironmentOptions>()
            .Bind(configuration.GetSection(
                EnvironmentOptions.SectionName))
            .ValidateOnStart();
    }

    private static void AddConfigurationValidators(
        IServiceCollection services)
    {
        services.TryAddEnumerable(
            ServiceDescriptor.Singleton<
                IValidateOptions<DatabaseOptions>,
                DatabaseOptionsValidator>());

        services.TryAddEnumerable(
            ServiceDescriptor.Singleton<
                IValidateOptions<EnvironmentOptions>,
                EnvironmentOptionsValidator>());
    }

    private static void AddCredentialProviders(
        IServiceCollection services)
    {
        services.TryAddSingleton<
            IDatabaseCredentialProvider,
            EnvironmentDatabaseCredentialProvider>();
    }

    private static void AddStartupValidation(
        IServiceCollection services)
    {
        services.TryAddSingleton<
            StartupConfigurationValidator>();
    }
}
