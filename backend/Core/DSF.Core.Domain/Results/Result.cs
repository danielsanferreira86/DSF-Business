using DSF.Core.Domain.Enumerations;

namespace DSF.Core.Domain.Results;

public class Result
{
    public bool IsSuccess { get; }

    public bool IsFailure => !IsSuccess;

    public Error Error { get; }

    private protected Result(bool isSuccess, Error error)
    {
        ArgumentNullException.ThrowIfNull(error);

        if (isSuccess && error.Type != ErrorType.None)
        {
            throw new ArgumentException(
                "Uma operação bem-sucedida não pode possuir erro.",
                nameof(error));
        }

        if (!isSuccess && error.Type == ErrorType.None)
        {
            throw new ArgumentException(
                "Uma operação malsucedida deve possuir um erro.",
                nameof(error));
        }

        IsSuccess = isSuccess;
        Error = error;
    }

    public static Result Success()
    {
        return new Result(true, Error.None);
    }

    public static Result Failure(Error error)
    {
        return new Result(false, error);
    }

    public static Result<T> Success<T>(T value)
        where T : notnull
    {
        return Result<T>.Success(value);
    }

    public static Result<T> Failure<T>(Error error)
        where T : notnull
    {
        return Result<T>.Failure(error);
    }
}
