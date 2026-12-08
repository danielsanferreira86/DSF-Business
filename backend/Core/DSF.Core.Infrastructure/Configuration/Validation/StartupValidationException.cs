namespace DSF.Core.Infrastructure.Configuration.Validation;

public sealed class StartupValidationException : Exception
{
    public StartupValidationException(string message)
        : base(message)
    {
    }
}
