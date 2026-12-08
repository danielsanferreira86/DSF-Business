using DSF.Core.Domain.Results;
using Xunit;

namespace DSF.Core.Domain.Tests.Results;

public sealed class ResultTTests
{
    [Theory]
    [InlineData(0L)]
    [InlineData(150L)]
    [InlineData(long.MaxValue)]
    public void Success_ShouldPreserveNumericValue(long value)
    {
        var result = Result<long>.Success(value);

        Assert.True(result.IsSuccess);
        Assert.False(result.IsFailure);
        Assert.Equal(value, result.Value);
        Assert.Equal(Error.None, result.Error);
    }

    [Fact]
    public void Success_ShouldPreserveReferenceValue()
    {
        const string value = "DSF Business";

        var result = Result<string>.Success(value);

        Assert.True(result.IsSuccess);
        Assert.Equal(value, result.Value);
    }

    [Fact]
    public void Success_ShouldAcceptFalseValue()
    {
        var result = Result<bool>.Success(false);

        Assert.True(result.IsSuccess);
        Assert.False(result.Value);
    }

    [Fact]
    public void Success_ShouldAcceptEmptyCollection()
    {
        var result = Result<long[]>.Success([]);

        Assert.True(result.IsSuccess);
        Assert.Empty(result.Value);
    }

    [Fact]
    public void Success_ShouldRejectNullValue()
    {
        Assert.Throws<ArgumentNullException>(() =>
            Result<string>.Success(null!));
    }

    [Fact]
    public void Failure_ShouldPreserveError()
    {
        var error = Error.Conflict(
            "PESSOA.CPF_DUPLICADO",
            "CPF já cadastrado.");

        var result = Result<long>.Failure(error);

        Assert.True(result.IsFailure);
        Assert.False(result.IsSuccess);
        Assert.Equal(error, result.Error);
    }

    [Fact]
    public void Failure_ShouldRejectValueAccess()
    {
        var result = Result<long>.Failure(
            Error.NotFound(
                "TESTE.NAO_ENCONTRADO",
                "Registro não encontrado."));

        Assert.Throws<InvalidOperationException>(() =>
        {
            _ = result.Value;
        });
    }

    [Fact]
    public void Failure_ShouldRejectReferenceValueAccess()
    {
        var result = Result<string>.Failure(
            Error.NotFound(
                "TESTE.NAO_ENCONTRADO",
                "Registro não encontrado."));

        Assert.Throws<InvalidOperationException>(() =>
        {
            _ = result.Value;
        });
    }

    [Fact]
    public void Failure_ShouldRejectErrorNone()
    {
        Assert.Throws<ArgumentException>(() =>
            Result<long>.Failure(Error.None));
    }

    [Fact]
    public void Failure_ShouldRejectNullError()
    {
        Assert.Throws<ArgumentNullException>(() =>
            Result<long>.Failure(null!));
    }

    [Fact]
    public void GenericResult_ShouldPreserveBaseContract()
    {
        Result result = Result<long>.Success(150L);

        Assert.True(result.IsSuccess);
        Assert.False(result.IsFailure);
        Assert.Equal(Error.None, result.Error);
    }
}
