using DSF.Core.Domain.Cadastro.Geografia;
using Xunit;

namespace DSF.Core.Domain.Tests.Cadastro.Geografia;

public sealed class CodigoPaisIso2Tests
{
    [Theory]
    [InlineData("BR")]
    [InlineData("US")]
    [InlineData("PT")]
    [InlineData("ZZ")]
    [InlineData("AA")]
    [InlineData("AZ")]
    [InlineData("ZA")]
    public void DeveAceitarFormatoAsciiMaiusculo(string codigo)
    {
        Assert.True(CodigoPaisIso2.EhValido(codigo));
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("B")]
    [InlineData("BRA")]
    [InlineData("br")]
    [InlineData("Br")]
    [InlineData("bR")]
    [InlineData("B1")]
    [InlineData("B_")]
    [InlineData("B\u00C1")]
    [InlineData("\uFF22\uFF32")]
    [InlineData("BR ")]
    [InlineData(" BR")]
    [InlineData("B ")]
    [InlineData(" B")]
    [InlineData("  ")]
    [InlineData("B\t")]
    [InlineData("B\n")]
    [InlineData("B\r")]
    [InlineData("B\0")]
    [InlineData("\0R")]
    [InlineData("B\u00A0")]
    [InlineData("B\u200B")]
    [InlineData("\uD83D\uDE00")]
    public void DeveRejeitarFormatoInvalido(string? codigo)
    {
        Assert.False(CodigoPaisIso2.EhValido(codigo));
    }
}
