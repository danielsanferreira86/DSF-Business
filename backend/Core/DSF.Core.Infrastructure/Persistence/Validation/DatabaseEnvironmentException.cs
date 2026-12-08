namespace DSF.Core.Infrastructure.Persistence.Validation;

internal sealed class DatabaseEnvironmentException : Exception
{
    public string Code { get; }

    public DatabaseEnvironmentException(
        string code,
        string message)
        : base(message)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(code);

        Code = code;
    }
}
