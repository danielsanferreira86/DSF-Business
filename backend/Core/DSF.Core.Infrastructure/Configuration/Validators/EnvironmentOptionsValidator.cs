using DSF.Core.Infrastructure.Configuration.Options;
using Microsoft.Extensions.Options;

namespace DSF.Core.Infrastructure.Configuration.Validators;

public sealed class EnvironmentOptionsValidator
    : IValidateOptions<EnvironmentOptions>
{
    public ValidateOptionsResult Validate(
        string? name,
        EnvironmentOptions options)
    {
        ArgumentNullException.ThrowIfNull(options);

        var errors = new List<string>();

        if (!IsSupportedEnvironment(options.Name))
        {
            errors.Add(
                "O ambiente informado não é suportado.");
        }

        if (!options.Enabled)
        {
            errors.Add(
                "O ambiente não está explicitamente habilitado.");
        }

        return errors.Count == 0
            ? ValidateOptionsResult.Success
            : ValidateOptionsResult.Fail(errors);
    }

    private static bool IsSupportedEnvironment(string name)
    {
        return name is
            EnvironmentOptions.Development or
            EnvironmentOptions.Test or
            EnvironmentOptions.Staging or
            EnvironmentOptions.Production;
    }
}
