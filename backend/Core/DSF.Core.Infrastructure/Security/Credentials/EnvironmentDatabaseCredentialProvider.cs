using DSF.Core.Infrastructure.Security.Exceptions;

namespace DSF.Core.Infrastructure.Security.Credentials;

public sealed class EnvironmentDatabaseCredentialProvider
    : IDatabaseCredentialProvider
{
    public const string PasswordVariableName =
        "DSF_DATABASE_PASSWORD";

    public string GetPassword()
    {
        var password = Environment.GetEnvironmentVariable(
            PasswordVariableName,
            EnvironmentVariableTarget.Process);

        if (string.IsNullOrWhiteSpace(password))
        {
            throw new DatabaseCredentialException(
                "A credencial de banco de dados não foi disponibilizada.");
        }

        return password;
    }
}
