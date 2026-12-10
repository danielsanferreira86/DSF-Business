using DSF.Core.Domain.Seguranca;
using Xunit;

namespace DSF.Core.Domain.Tests.Seguranca;

public sealed class CodigoPerfilTests
{
    [Theory]
    [InlineData(null, false, false, false)]
    [InlineData("", false, false, false)]
    [InlineData("Az_09", false, false, true)]
    [InlineData("DSF", false, false, true)]
    [InlineData("DSF_A", true, true, true)]
    [InlineData("DSF_A", true, false, false)]
    [InlineData("dsf_A", true, true, false)]
    [InlineData("dSf_A", false, true, false)]
    [InlineData("DſF_A", false, false, false)]
    [InlineData("Ａ", false, false, false)]
    [InlineData("AÇÃO", false, false, false)]
    [InlineData(" A", false, false, false)]
    [InlineData("A B", false, false, false)]
    [InlineData("A ", false, false, false)]
    [InlineData("A\tB", false, false, false)]
    [InlineData("A\0B", false, false, false)]
    [InlineData("A-B", false, false, false)]
    public void ValidaContrato(string? codigo, bool nativo, bool protegido, bool esperado)
    {
        Assert.Equal(esperado, CodigoPerfil.EhValido(codigo, nativo, protegido));
    }

    [Fact]
    public void RespeitaComprimentoDaColuna()
    {
        Assert.True(CodigoPerfil.EhValido("A", false, false));
        Assert.True(CodigoPerfil.EhValido(new string('a', 50), false, false));
        Assert.False(CodigoPerfil.EhValido(new string('a', 51), false, false));
    }
}
