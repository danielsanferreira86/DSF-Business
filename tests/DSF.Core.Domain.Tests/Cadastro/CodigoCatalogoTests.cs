using DSF.Core.Domain.Cadastro;
using Xunit;

namespace DSF.Core.Domain.Tests.Cadastro;

public sealed class CodigoCatalogoTests
{
    [Theory]
    [InlineData(null, false, false)]
    [InlineData("", false, false)]
    [InlineData("Az_09", false, true)]
    [InlineData("DSF_CORE", true, true)]
    [InlineData("Dsf_CORE", true, false)]
    [InlineData("dSf_CORE", false, false)]
    [InlineData("DſF_A", false, false)]
    [InlineData("Ａ", false, false)]
    [InlineData("é", false, false)]
    [InlineData("a ", false, false)]
    [InlineData(" a", false, false)]
    [InlineData("a b", false, false)]
    [InlineData("a\0b", false, false)]
    [InlineData("a\tb", false, false)]
    public void ValidaEntradaSemNormalizar(string? valor, bool nativo, bool esperado)
    {
        Assert.Equal(esperado, CodigoCatalogo.EhValidoParaTipo(valor, nativo));
        Assert.Equal(esperado, CodigoCatalogo.EhValidoParaUnidadeMedida(valor, nativo));
    }

    [Fact]
    public void PreservaOsLimitesDeCadaCadastro()
    {
        Assert.True(CodigoCatalogo.EhValidoParaTipo(new string('A', 50), false));
        Assert.False(CodigoCatalogo.EhValidoParaTipo(new string('A', 51), false));
        Assert.True(CodigoCatalogo.EhValidoParaUnidadeMedida(new string('A', 10), false));
        Assert.False(CodigoCatalogo.EhValidoParaUnidadeMedida(new string('A', 11), false));
    }
}
