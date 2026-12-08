namespace DSF.Core.Domain.Results;

public sealed class Result<T> : Result
    where T : notnull
{
    private readonly T? _value;

    public T Value
    {
        get
        {
            if (IsFailure)
            {
                throw new InvalidOperationException(
                    "Não é possível acessar o valor de uma operação malsucedida.");
            }

            return _value!;
        }
    }

    private Result(T value)
        : base(true, Error.None)
    {
        ArgumentNullException.ThrowIfNull(value);

        _value = value;
    }

    private Result(Error error)
        : base(false, error)
    {
        _value = default;
    }

    public static Result<T> Success(T value)
    {
        return new Result<T>(value);
    }

    public new static Result<T> Failure(Error error)
    {
        return new Result<T>(error);
    }
}
