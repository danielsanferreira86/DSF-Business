using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using Microsoft.Extensions.Options;

namespace DSF.Core.Infrastructure.Configuration.Validators;

public sealed class DatabaseOptionsValidator
    : IValidateOptions<DatabaseOptions>
{
    public ValidateOptionsResult Validate(
        string? name,
        DatabaseOptions options)
    {
        ArgumentNullException.ThrowIfNull(options);

        var errors = new List<string>();

        ValidateProvider(options, errors);

        ValidateConnectionSettings(options, errors);

        ValidateEnvironmentIdentity(options, errors);

        ValidateTimeouts(options, errors);

        return errors.Count == 0
            ? ValidateOptionsResult.Success
            : ValidateOptionsResult.Fail(errors);
    }

    private static void ValidateProvider(
        DatabaseOptions options,
        ICollection<string> errors)
    {
        if (!Enum.IsDefined(options.Provider))
        {
            errors.Add(
                "O provedor de banco de dados não é suportado.");
        }
    }

    private static void ValidateConnectionSettings(
        DatabaseOptions options,
        ICollection<string> errors)
    {
        if (string.IsNullOrWhiteSpace(options.Server))
        {
            errors.Add(
                "O servidor de banco de dados é obrigatório.");
        }

        if (string.IsNullOrWhiteSpace(options.Name))
        {
            errors.Add(
                "O nome do banco de dados é obrigatório.");
        }

        if (string.IsNullOrWhiteSpace(options.Username))
        {
            errors.Add(
                "O usuário técnico do banco de dados é obrigatório.");
        }

        if (options.Port is < 1 or > 65535)
        {
            errors.Add(
                "A porta do banco de dados deve estar entre 1 e 65535.");
        }

        if (options.Provider == DatabaseProvider.PostgreSql &&
            options.Port is null)
        {
            errors.Add(
                "A porta do PostgreSQL deve ser informada explicitamente.");
        }
    }

    private static void ValidateEnvironmentIdentity(
        DatabaseOptions options,
        ICollection<string> errors)
    {
        if (options.ExpectedEnvironmentId == Guid.Empty)
        {
            errors.Add(
                "A identidade esperada do banco de dados é obrigatória.");
        }
    }

    private static void ValidateTimeouts(
        DatabaseOptions options,
        ICollection<string> errors)
    {
        if (options.Timeouts is null)
        {
            errors.Add(
                "A configuração de timeouts é obrigatória.");

            return;
        }

        if (options.Timeouts.ConnectionTimeoutSeconds is < 1 or > 120)
        {
            errors.Add(
                "O timeout de conexão deve estar entre 1 e 120 segundos.");
        }

        if (options.Timeouts.CommandTimeoutSeconds is < 1 or > 600)
        {
            errors.Add(
                "O timeout de comandos deve estar entre 1 e 600 segundos.");
        }
    }
}
