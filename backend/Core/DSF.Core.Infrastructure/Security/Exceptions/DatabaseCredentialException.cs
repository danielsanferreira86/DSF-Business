namespace DSF.Core.Infrastructure.Security.Exceptions;

public sealed class DatabaseCredentialException : Exception
{
    public DatabaseCredentialException(string message)
        : base(message)
    {
    }
}
