using DSF.Core.Domain.Enumerations;
using DSF.Core.Domain.Results;
using Xunit;

namespace DSF.Core.Domain.Tests.Results;

public sealed class ErrorTests
{
    [Fact]
    public void None_ShouldRepresentAbsenceOfError()
    {
        Assert.Equal(string.Empty, Error.None.Code);
        Assert.Equal(string.Empty, Error.None.Message);
        Assert.Equal(ErrorType.None, Error.None.Type);
    }

    [Fact]
    public void Constructor_ShouldPreserveProperties()
    {
        var error = new Error(
            "PESSOA.CPF_INVALIDO",
            "CPF inválido.",
            ErrorType.Validation);

        Assert.Equal("PESSOA.CPF_INVALIDO", error.Code);
        Assert.Equal("CPF inválido.", error.Message);
        Assert.Equal(ErrorType.Validation, error.Type);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData(" ")]
    public void Constructor_ShouldRejectInvalidCode(
        string? code)
    {
        Assert.ThrowsAny<ArgumentException>(() =>
            new Error(
                code!,
                "Mensagem válida.",
                ErrorType.Validation));
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData(" ")]
    public void Constructor_ShouldRejectInvalidMessage(
        string? message)
    {
        Assert.ThrowsAny<ArgumentException>(() =>
            new Error(
                "TESTE.ERRO",
                message!,
                ErrorType.Validation));
    }

    [Theory]
    [InlineData(ErrorType.None)]
    [InlineData((ErrorType)(-1))]
    [InlineData((ErrorType)999)]
    public void Constructor_ShouldRejectInvalidType(
        ErrorType type)
    {
        Assert.Throws<ArgumentOutOfRangeException>(() =>
            new Error(
                "TESTE.ERRO",
                "Mensagem válida.",
                type));
    }

    [Fact]
    public void EqualErrors_ShouldHaveValueEquality()
    {
        var first = Error.Validation(
            "TESTE.ERRO",
            "Mensagem.");

        var second = Error.Validation(
            "TESTE.ERRO",
            "Mensagem.");

        Assert.Equal(first, second);
        Assert.Equal(first.GetHashCode(), second.GetHashCode());
    }

    [Fact]
    public void DifferentErrors_ShouldNotBeEqual()
    {
        var first = Error.Validation(
            "TESTE.ERRO",
            "Mensagem.");

        var second = Error.Conflict(
            "TESTE.ERRO",
            "Mensagem.");

        Assert.NotEqual(first, second);
    }

    [Theory]
    [InlineData(ErrorType.Validation)]
    [InlineData(ErrorType.NotFound)]
    [InlineData(ErrorType.Conflict)]
    [InlineData(ErrorType.Unauthorized)]
    [InlineData(ErrorType.Forbidden)]
    [InlineData(ErrorType.Concurrency)]
    [InlineData(ErrorType.BusinessRule)]
    [InlineData(ErrorType.Unexpected)]
    public void Factory_ShouldCreateExpectedErrorType(
        ErrorType type)
    {
        const string code = "TESTE.ERRO";
        const string message = "Mensagem.";

        var error = type switch
        {
            ErrorType.Validation =>
                Error.Validation(code, message),

            ErrorType.NotFound =>
                Error.NotFound(code, message),

            ErrorType.Conflict =>
                Error.Conflict(code, message),

            ErrorType.Unauthorized =>
                Error.Unauthorized(code, message),

            ErrorType.Forbidden =>
                Error.Forbidden(code, message),

            ErrorType.Concurrency =>
                Error.Concurrency(code, message),

            ErrorType.BusinessRule =>
                Error.BusinessRule(code, message),

            ErrorType.Unexpected =>
                Error.Unexpected(code, message),

            _ => throw new ArgumentOutOfRangeException(nameof(type))
        };

        Assert.Equal(type, error.Type);
        Assert.Equal(code, error.Code);
        Assert.Equal(message, error.Message);
    }
}
