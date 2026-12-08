namespace DSF.Core.Domain.Enumerations;

public enum ErrorType
{
    None = 0,
    Validation = 1,
    NotFound = 2,
    Conflict = 3,
    Unauthorized = 4,
    Forbidden = 5,
    Concurrency = 6,
    BusinessRule = 7,
    Unexpected = 8
}
