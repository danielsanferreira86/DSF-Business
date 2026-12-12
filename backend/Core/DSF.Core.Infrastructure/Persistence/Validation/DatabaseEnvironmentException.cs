namespace DSF.Core.Infrastructure.Persistence.Validation;

public sealed class DatabaseEnvironmentException : Exception
{
    public string Code { get; }

    public DatabaseEnvironmentException(
        string code,
        string message,
        Exception? innerException = null)
        : base(message, innerException)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(code);

        Code = code;
    }
}
