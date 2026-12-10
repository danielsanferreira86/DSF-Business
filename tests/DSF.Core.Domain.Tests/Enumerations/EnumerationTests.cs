using DSF.Core.Domain.Enumerations;
using Xunit;

namespace DSF.Core.Domain.Tests.Enumerations;

public sealed class EnumerationTests
{
    [Fact]
    public void DeploymentProfile_ShouldPreserveCodes()
    {
        Assert.Equal(1, (short)PerfilImplantacao.Standalone);
        Assert.Equal(2, (short)PerfilImplantacao.Corporate);
        Assert.Equal(3, (short)PerfilImplantacao.Distributed);

        Assert.Equal(3, Enum.GetValues<PerfilImplantacao>().Length);
    }

    [Fact]
    public void IdentificationStrategy_ShouldPreserveCodes()
    {
        Assert.Equal(1, (short)EstrategiaIdentificacao.Local);
        Assert.Equal(2, (short)EstrategiaIdentificacao.Hybrid);

        Assert.Equal(2, Enum.GetValues<EstrategiaIdentificacao>().Length);
    }

    [Fact]
    public void DatabaseProvider_ShouldPreserveCodes()
    {
        Assert.Equal(1, (int)DatabaseProvider.SqlServer);
        Assert.Equal(2, (int)DatabaseProvider.PostgreSql);

        Assert.Equal(2, Enum.GetValues<DatabaseProvider>().Length);
    }

    [Fact]
    public void ScriptCategory_ShouldPreserveCodes()
    {
        Assert.Equal(1, (short)CategoriaScript.Migracao);
        Assert.Equal(2, (short)CategoriaScript.Seed);
        Assert.Equal(3, (short)CategoriaScript.Manutencao);
        Assert.Equal(4, (short)CategoriaScript.Validacao);

        Assert.Equal(4, Enum.GetValues<CategoriaScript>().Length);
    }

    [Fact]
    public void ParameterScope_ShouldPreserveCodes()
    {
        Assert.Equal(1, (short)EscopoParametro.Implantacao);
        Assert.Equal(2, (short)EscopoParametro.Organizacao);
        Assert.Equal(3, (short)EscopoParametro.Empresa);
        Assert.Equal(4, (short)EscopoParametro.Estabelecimento);
        Assert.Equal(5, (short)EscopoParametro.Usuario);

        Assert.Equal(5, Enum.GetValues<EscopoParametro>().Length);
    }

    [Fact]
    public void ParameterType_ShouldPreserveCodes()
    {
        Assert.Equal(1, (short)TipoParametro.Booleano);
        Assert.Equal(2, (short)TipoParametro.Inteiro);
        Assert.Equal(3, (short)TipoParametro.Decimal);
        Assert.Equal(4, (short)TipoParametro.Texto);
        Assert.Equal(5, (short)TipoParametro.Data);
        Assert.Equal(6, (short)TipoParametro.Hora);
        Assert.Equal(7, (short)TipoParametro.Opcao);
        Assert.Equal(8, (short)TipoParametro.Json);

        Assert.Equal(8, Enum.GetValues<TipoParametro>().Length);
    }

    [Fact]
    public void UserCategory_ShouldPreserveCodes()
    {
        Assert.Equal(1, (short)CategoriaUsuario.Implantador);
        Assert.Equal(2, (short)CategoriaUsuario.AdministradorDsf);
        Assert.Equal(3, (short)CategoriaUsuario.AdministradorContratante);
        Assert.Equal(4, (short)CategoriaUsuario.Convencional);

        Assert.Equal(4, Enum.GetValues<CategoriaUsuario>().Length);
    }

    [Fact]
    public void UserStatus_ShouldPreserveCodes()
    {
        Assert.Equal(1, (short)SituacaoUsuario.Ativo);
        Assert.Equal(2, (short)SituacaoUsuario.Inativo);
        Assert.Equal(3, (short)SituacaoUsuario.Bloqueado);
        Assert.Equal(4, (short)SituacaoUsuario.AguardandoAtivacao);

        Assert.Equal(4, Enum.GetValues<SituacaoUsuario>().Length);
    }

    [Fact]
    public void AuditOrigin_ShouldPreserveNumericDomain()
    {
        short[] expected = [1, 2, 3, 4, 5, 6, 7, 8];
        OrigemAuditoria[] nominal =
        [
            OrigemAuditoria.Usuario, OrigemAuditoria.Automatica, OrigemAuditoria.Atualizacao,
            OrigemAuditoria.Migracao, OrigemAuditoria.Integracao, OrigemAuditoria.Sincronizacao,
            OrigemAuditoria.BancoDireto, OrigemAuditoria.Implantacao
        ];
        Assert.Equal(expected, nominal.Select(value => (short)value).ToArray());
        Assert.False(Enum.IsDefined((OrigemAuditoria)0));
        Assert.False(Enum.IsDefined((OrigemAuditoria)9));

        var actual = Enum.GetValues<OrigemAuditoria>()
            .Select(value => (short)value)
            .ToArray();

        Assert.Equal(expected, actual);
    }

    [Fact]
    public void AuditLevel_ShouldPreserveCodes()
    {
        Assert.Equal(1, (short)NivelAuditoria.Essencial);
        Assert.Equal(2, (short)NivelAuditoria.Detalhado);
        Assert.Equal(3, (short)NivelAuditoria.Integral);

        Assert.Equal(3, Enum.GetValues<NivelAuditoria>().Length);
    }

    [Fact]
    public void ErrorType_ShouldPreserveCodes()
    {
        Assert.Equal(0, (int)ErrorType.None);
        Assert.Equal(1, (int)ErrorType.Validation);
        Assert.Equal(2, (int)ErrorType.NotFound);
        Assert.Equal(3, (int)ErrorType.Conflict);
        Assert.Equal(4, (int)ErrorType.Unauthorized);
        Assert.Equal(5, (int)ErrorType.Forbidden);
        Assert.Equal(6, (int)ErrorType.Concurrency);
        Assert.Equal(7, (int)ErrorType.BusinessRule);
        Assert.Equal(8, (int)ErrorType.Unexpected);

        Assert.Equal(9, Enum.GetValues<ErrorType>().Length);
    }

    [Theory]
    [InlineData(typeof(PerfilImplantacao))]
    [InlineData(typeof(EstrategiaIdentificacao))]
    [InlineData(typeof(CategoriaScript))]
    [InlineData(typeof(EscopoParametro))]
    [InlineData(typeof(TipoParametro))]
    [InlineData(typeof(CategoriaUsuario))]
    [InlineData(typeof(SituacaoUsuario))]
    [InlineData(typeof(OrigemAuditoria))]
    [InlineData(typeof(NivelAuditoria))]
    public void PersistedEnums_ShouldUseInt16(Type enumType)
    {
        Assert.Equal(
            typeof(short),
            Enum.GetUnderlyingType(enumType));
    }

    [Theory]
    [InlineData((short)0)]
    [InlineData((short)-1)]
    [InlineData((short)4)]
    [InlineData(short.MaxValue)]
    public void DeploymentProfile_ShouldRejectUndefinedCodes(
        short code)
    {
        Assert.False(
            Enum.IsDefined((PerfilImplantacao)code));
    }
}
