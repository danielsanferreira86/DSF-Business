using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Security.Credentials;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Options;

namespace DSF.Core.Infrastructure.Configuration.Validation;

public sealed class StartupConfigurationValidator
{
    private readonly IConfiguration _configuration;
    private readonly IOptions<EnvironmentOptions> _environmentOptions;
    private readonly IOptions<DatabaseOptions> _databaseOptions;
    private readonly IDatabaseCredentialProvider _credentialProvider;

    public StartupConfigurationValidator(
        IConfiguration configuration,
        IOptions<EnvironmentOptions> environmentOptions,
        IOptions<DatabaseOptions> databaseOptions,
        IDatabaseCredentialProvider credentialProvider)
    {
        _configuration = configuration;
        _environmentOptions = environmentOptions;
        _databaseOptions = databaseOptions;
        _credentialProvider = credentialProvider;
    }

    public void Validate(string hostEnvironment)
    {
        ValidateHostEnvironment(hostEnvironment);

        var environment = _environmentOptions.Value;

        ValidateEnvironmentConsistency(
            hostEnvironment,
            environment);

        ValidateExplicitProvider();

        var database = _databaseOptions.Value;

        ValidateDatabaseTarget(
            environment,
            database);

        ValidateDatabaseEndpoint(database);

        ValidateCredential();
    }

    private static void ValidateHostEnvironment(
        string hostEnvironment)
    {
        if (hostEnvironment is not
            (EnvironmentOptions.Development or
             EnvironmentOptions.Test))
        {
            throw new StartupValidationException(
                "Ambiente de execução não autorizado.");
        }
    }

    private static void ValidateEnvironmentConsistency(
        string hostEnvironment,
        EnvironmentOptions environment)
    {
        if (!string.Equals(
            hostEnvironment,
            environment.Name,
            StringComparison.Ordinal))
        {
            throw new StartupValidationException(
                "O ambiente configurado diverge do ambiente do host.");
        }

        if (!environment.Enabled)
        {
            throw new StartupValidationException(
                "O ambiente não está habilitado.");
        }
    }

    private void ValidateExplicitProvider()
    {
        var provider = _configuration[
            $"{DatabaseOptions.SectionName}:Provider"];

        if (provider is not
            (nameof(DatabaseProvider.SqlServer) or
             nameof(DatabaseProvider.PostgreSql)))
        {
            throw new StartupValidationException(
                "O provedor de banco deve ser selecionado explicitamente.");
        }
    }

    private static void ValidateDatabaseTarget(
        EnvironmentOptions environment,
        DatabaseOptions database)
    {
        var expectedDatabase = environment.Name switch
        {
            EnvironmentOptions.Development =>
                "dsf_business_dev",

            EnvironmentOptions.Test =>
                "dsf_business_test",

            _ => throw new StartupValidationException(
                "Ambiente sem destino de persistência autorizado.")
        };

        var expectedUsername = environment.Name switch
        {
            EnvironmentOptions.Development =>
                "dsf_dev_app",

            EnvironmentOptions.Test =>
                "dsf_test_app",

            _ => throw new StartupValidationException(
                "Ambiente sem identidade técnica autorizada.")
        };

        if (!string.Equals(
            database.Name,
            expectedDatabase,
            StringComparison.Ordinal))
        {
            throw new StartupValidationException(
                "O banco de dados não corresponde ao ambiente autorizado.");
        }

        if (!string.Equals(
            database.Username,
            expectedUsername,
            StringComparison.Ordinal))
        {
            throw new StartupValidationException(
                "A identidade técnica não corresponde ao ambiente autorizado.");
        }
    }

    private static void ValidateDatabaseEndpoint(
        DatabaseOptions database)
    {
        switch (database.Provider)
        {
            case DatabaseProvider.SqlServer:

                ValidateSqlServerEndpoint(database);

                break;

            case DatabaseProvider.PostgreSql:

                ValidatePostgreSqlEndpoint(database);

                break;

            default:

                throw new StartupValidationException(
                    "Provedor de persistência não autorizado.");
        }
    }

    private static void ValidateSqlServerEndpoint(
        DatabaseOptions database)
    {
        if (!string.Equals(
            database.Server,
            @".\SQLEXPRESS",
            StringComparison.Ordinal))
        {
            throw new StartupValidationException(
                "Servidor SQL Server não autorizado.");
        }

        if (database.Port.HasValue)
        {
            throw new StartupValidationException(
                "A instância SQL Server não permite porta explícita.");
        }
    }

    private static void ValidatePostgreSqlEndpoint(
        DatabaseOptions database)
    {
        if (!string.Equals(
            database.Server,
            "localhost",
            StringComparison.Ordinal))
        {
            throw new StartupValidationException(
                "Servidor PostgreSQL não autorizado.");
        }

        if (database.Port != 5432)
        {
            throw new StartupValidationException(
                "Porta PostgreSQL não autorizada.");
        }
    }

    private void ValidateCredential()
    {
        var password = _credentialProvider.GetPassword();

        if (string.IsNullOrWhiteSpace(password))
        {
            throw new StartupValidationException(
                "A credencial de persistência não está disponível.");
        }
    }
}
