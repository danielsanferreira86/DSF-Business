using DSF.Core.Infrastructure.Security.Credentials;

namespace DSF.Core.Infrastructure.Tests.Persistence.Fakes;

internal sealed class FakeDatabaseCredentialProvider
    : IDatabaseCredentialProvider
{
    public int GetPasswordCalls { get; private set; }

    public string Password { get; set; }
        = "SenhaFicticia123";

    public Exception? CredentialException { get; set; }

    public string GetPassword()
    {
        GetPasswordCalls++;

        if (CredentialException is not null)
        {
            throw CredentialException;
        }

        return Password;
    }
}
