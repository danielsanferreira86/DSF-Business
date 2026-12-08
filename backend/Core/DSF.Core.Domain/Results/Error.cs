using DSF.Core.Domain.Enumerations;

namespace DSF.Core.Domain.Results;

public sealed record Error
{
    public static Error None { get; } = new();

    public string Code { get; }

    public string Message { get; }

    public ErrorType Type { get; }

    private Error()
    {
        Code = string.Empty;
        Message = string.Empty;
        Type = ErrorType.None;
    }

    public Error(
        string code,
        string message,
        ErrorType type)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(code);
        ArgumentException.ThrowIfNullOrWhiteSpace(message);

        if (type == ErrorType.None ||
            !Enum.IsDefined(type))
        {
            throw new ArgumentOutOfRangeException(nameof(type));
        }

        Code = code;
        Message = message;
        Type = type;
    }

    public static Error Validation(string code, string message)
    {
        return new Error(code, message, ErrorType.Validation);
    }

    public static Error NotFound(string code, string message)
    {
        return new Error(code, message, ErrorType.NotFound);
    }

    public static Error Conflict(string code, string message)
    {
        return new Error(code, message, ErrorType.Conflict);
    }

    public static Error Unauthorized(string code, string message)
    {
        return new Error(code, message, ErrorType.Unauthorized);
    }

    public static Error Forbidden(string code, string message)
    {
        return new Error(code, message, ErrorType.Forbidden);
    }

    public static Error Concurrency(string code, string message)
    {
        return new Error(code, message, ErrorType.Concurrency);
    }

    public static Error BusinessRule(string code, string message)
    {
        return new Error(code, message, ErrorType.BusinessRule);
    }

    public static Error Unexpected(string code, string message)
    {
        return new Error(code, message, ErrorType.Unexpected);
    }
}
