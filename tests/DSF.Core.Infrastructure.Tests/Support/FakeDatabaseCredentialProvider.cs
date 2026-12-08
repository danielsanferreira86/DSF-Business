using DSF.Core.Infrastructure.Security.Credentials;

namespace DSF.Core.Infrastructure.Tests.Support;

internal sealed class FakeDatabaseCredentialProvider
    : IDatabaseCredentialProvider
{
    private readonly string _password;

    public int Calls { get; private set; }

    public FakeDatabaseCredentialProvider(
        string password = "synthetic-test-password")
    {
        _password = password;
    }

    public string GetPassword()
    {
        Calls++;

        return _password;
    }
}
