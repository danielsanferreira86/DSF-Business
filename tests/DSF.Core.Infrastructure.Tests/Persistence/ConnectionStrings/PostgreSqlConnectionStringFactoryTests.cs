using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Persistence.ConnectionStrings;
using Npgsql;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.Persistence.ConnectionStrings;

public sealed class PostgreSqlConnectionStringFactoryTests
{
    private const string TestPassword = "Teste;123=\"ABC\"";

    private readonly PostgreSqlConnectionStringFactory
        _factory = new();

    [Fact]
    public void Provider_DeveSerPostgreSql()
    {
        Assert.Equal(
            DatabaseProvider.PostgreSql,
            _factory.Provider);
    }

    [Fact]
    public void CreateConnectionString_DevePreservarDestino()
    {
        var builder = CreateBuilder();

        Assert.Equal("localhost", builder.Host);
        Assert.Equal(5432, builder.Port);
        Assert.Equal("dsf_business_test", builder.Database);
        Assert.Equal("dsf_test_app", builder.Username);
    }

    [Fact]
    public void CreateConnectionString_DevePreservarSenhaEspecial()
    {
        var builder = CreateBuilder();

        Assert.Equal(TestPassword, builder.Password);
    }

    [Fact]
    public void CreateConnectionString_DeveAplicarSeguranca()
    {
        var builder = CreateBuilder();

        Assert.False(builder.PersistSecurityInfo);
        Assert.Equal(SslMode.VerifyFull, builder.SslMode);
    }

    [Fact]
    public void CreateConnectionString_DeveConfigurarPooling()
    {
        var builder = CreateBuilder();

        Assert.True(builder.Pooling);
        Assert.False(builder.Multiplexing);
        Assert.False(builder.NoResetOnClose);
    }

    [Fact]
    public void CreateConnectionString_DeveAplicarTimeouts()
    {
        var builder = CreateBuilder();

        Assert.Equal(15, builder.Timeout);
        Assert.Equal(30, builder.CommandTimeout);
    }

    [Fact]
    public void CreateConnectionString_DeveIdentificarAplicacao()
    {
        var builder = CreateBuilder();

        Assert.Equal("DSF Business", builder.ApplicationName);
    }

    [Fact]
    public void CreateConnectionString_DeveConsiderarPorta()
    {
        var options = CreateOptions(port: 5433);

        var builder = new NpgsqlConnectionStringBuilder(
            _factory.CreateConnectionString(
                options,
                TestPassword));

        Assert.Equal(5433, builder.Port);
    }

    [Fact]
    public void CreateConnectionString_DeveRejeitarPortaAusente()
    {
        Assert.ThrowsAny<ArgumentException>(() =>
            _factory.CreateConnectionString(
                CreateOptions(port: null),
                TestPassword));
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("   ")]
    public void CreateConnectionString_DeveRejeitarSenhaInvalida(
        string? password)
    {
        Assert.ThrowsAny<ArgumentException>(() =>
            _factory.CreateConnectionString(
                CreateOptions(),
                password!));
    }

    [Fact]
    public void CreateConnectionString_DeveRejeitarOutroProvedor()
    {
        var options = CreateOptions(
            provider: DatabaseProvider.SqlServer);

        Assert.ThrowsAny<ArgumentException>(() =>
            _factory.CreateConnectionString(
                options,
                TestPassword));
    }

    [Fact]
    public void CreateConnectionString_DeveRejeitarOptionsNulo()
    {
        Assert.Throws<ArgumentNullException>(() =>
            _factory.CreateConnectionString(
                null!,
                TestPassword));
    }

    private NpgsqlConnectionStringBuilder CreateBuilder()
    {
        return new NpgsqlConnectionStringBuilder(
            _factory.CreateConnectionString(
                CreateOptions(),
                TestPassword));
    }

    private static DatabaseOptions CreateOptions(
        DatabaseProvider provider = DatabaseProvider.PostgreSql,
        int? port = 5432)
    {
        return new DatabaseOptions
        {
            Provider = provider,
            Server = "localhost",
            Port = port,
            Name = "dsf_business_test",
            Username = "dsf_test_app",
            ExpectedEnvironmentId = Guid.NewGuid(),

            Timeouts = new DatabaseTimeoutOptions
            {
                ConnectionTimeoutSeconds = 15,
                CommandTimeoutSeconds = 30
            }
        };
    }
}
