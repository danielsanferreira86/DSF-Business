using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Persistence.ConnectionStrings;
using Microsoft.Data.SqlClient;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.Persistence.ConnectionStrings;

public sealed class SqlServerConnectionStringFactoryTests
{
    private const string TestPassword = "Teste;123=\"ABC\"";

    private readonly SqlServerConnectionStringFactory
        _factory = new();

    [Fact]
    public void Provider_DeveSerSqlServer()
    {
        Assert.Equal(
            DatabaseProvider.SqlServer,
            _factory.Provider);
    }

    [Fact]
    public void CreateConnectionString_DevePreservarDestino()
    {
        var builder = CreateBuilder();

        Assert.Equal(@".\SQLEXPRESS", builder.DataSource);
        Assert.Equal("dsf_business_test", builder.InitialCatalog);
        Assert.Equal("dsf_test_app", builder.UserID);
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

        Assert.False(builder.IntegratedSecurity);
        Assert.False(builder.PersistSecurityInfo);
        Assert.False(builder.TrustServerCertificate);

        Assert.Equal(
            SqlConnectionEncryptOption.Mandatory,
            builder.Encrypt);
    }

    [Fact]
    public void CreateConnectionString_DeveConfigurarPooling()
    {
        var builder = CreateBuilder();

        Assert.True(builder.Pooling);
        Assert.False(builder.MultipleActiveResultSets);
        Assert.Equal(0, builder.ConnectRetryCount);
    }

    [Fact]
    public void CreateConnectionString_DeveAplicarTimeouts()
    {
        var builder = CreateBuilder();

        Assert.Equal(15, builder.ConnectTimeout);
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
        var options = CreateOptions(
            server: "localhost",
            port: 1433);

        var builder = new SqlConnectionStringBuilder(
            _factory.CreateConnectionString(
                options,
                TestPassword));

        Assert.Equal("localhost,1433", builder.DataSource);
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
            provider: DatabaseProvider.PostgreSql);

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

    private SqlConnectionStringBuilder CreateBuilder()
    {
        return new SqlConnectionStringBuilder(
            _factory.CreateConnectionString(
                CreateOptions(),
                TestPassword));
    }

    private static DatabaseOptions CreateOptions(
        DatabaseProvider provider = DatabaseProvider.SqlServer,
        string server = @".\SQLEXPRESS",
        int? port = null)
    {
        return new DatabaseOptions
        {
            Provider = provider,
            Server = server,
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
