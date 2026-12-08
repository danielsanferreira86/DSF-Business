using DSF.Core.Domain.Results;
using Xunit;

namespace DSF.Core.Domain.Tests.Results;

public sealed class ResultTests
{
    [Fact]
    public void Success_ShouldRepresentSuccessfulOperation()
    {
        var result = Result.Success();

        Assert.True(result.IsSuccess);
        Assert.False(result.IsFailure);
        Assert.Equal(Error.None, result.Error);
    }

    [Fact]
    public void Failure_ShouldPreserveError()
    {
        var error = Error.BusinessRule(
            "PESSOA.POSSUI_MOVIMENTACOES",
            "A pessoa possui movimentações.");

        var result = Result.Failure(error);

        Assert.False(result.IsSuccess);
        Assert.True(result.IsFailure);
        Assert.Equal(error, result.Error);
    }

    [Fact]
    public void Failure_ShouldRejectErrorNone()
    {
        Assert.Throws<ArgumentException>(() =>
            Result.Failure(Error.None));
    }

    [Fact]
    public void Failure_ShouldRejectNullError()
    {
        Assert.Throws<ArgumentNullException>(() =>
            Result.Failure(null!));
    }

    [Fact]
    public void GenericSuccessFactory_ShouldPreserveValue()
    {
        var result = Result.Success(150L);

        Assert.IsType<Result<long>>(result);
        Assert.True(result.IsSuccess);
        Assert.Equal(150L, result.Value);
        Assert.Equal(Error.None, result.Error);
    }

    [Fact]
    public void GenericFailureFactory_ShouldPreserveError()
    {
        var error = Error.NotFound(
            "PESSOA.NAO_ENCONTRADA",
            "Pessoa não encontrada.");

        var result = Result.Failure<long>(error);

        Assert.IsType<Result<long>>(result);
        Assert.True(result.IsFailure);
        Assert.Equal(error, result.Error);
    }
}
