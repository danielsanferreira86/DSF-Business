using System.Data;
using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Persistence.Providers.PostgreSql;
using DSF.Core.Infrastructure.Persistence.Providers.SqlServer;
using Microsoft.Data.SqlClient;
using Npgsql;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.Persistence.Providers;

public sealed class DatabaseProviderTests
{
    private const string SqlServerConnectionString =
        """
        Server=localhost;
        Database=dsf_business_test;
        User ID=dsf_test_app;
        Password=SenhaFicticia123;
        Encrypt=True;
        TrustServerCertificate=False;
        """;

    private const string PostgreSqlConnectionString =
        """
        Host=localhost;
        Port=5432;
        Database=dsf_business_test;
        Username=dsf_test_app;
        Password=SenhaFicticia123;
        SSL Mode=VerifyFull;
        """;

    [Fact]
    public void SqlServerProvider_DeveIdentificarProvedor()
    {
        var provider = new SqlServerProvider();

        Assert.Equal(
            DatabaseProvider.SqlServer,
            provider.Provider);
    }

    [Fact]
    public void PostgreSqlProvider_DeveIdentificarProvedor()
    {
        var provider = new PostgreSqlProvider();

        Assert.Equal(
            DatabaseProvider.PostgreSql,
            provider.Provider);
    }

    [Fact]
    public void SqlServerProvider_DeveCriarConexaoFechada()
    {
        var provider = new SqlServerProvider();

        using var connection =
            provider.CreateConnection(
                SqlServerConnectionString);

        Assert.IsType<SqlConnection>(connection);
        Assert.Equal(ConnectionState.Closed, connection.State);
    }

    [Fact]
    public void PostgreSqlProvider_DeveCriarConexaoFechada()
    {
        var provider = new PostgreSqlProvider();

        using var connection =
            provider.CreateConnection(
                PostgreSqlConnectionString);

        Assert.IsType<NpgsqlConnection>(connection);
        Assert.Equal(ConnectionState.Closed, connection.State);
    }

    [Fact]
    public void SqlServerProvider_DeveCriarInstanciasIndependentes()
    {
        var provider = new SqlServerProvider();

        using var first =
            provider.CreateConnection(
                SqlServerConnectionString);

        using var second =
            provider.CreateConnection(
                SqlServerConnectionString);

        Assert.NotSame(first, second);
    }

    [Fact]
    public void PostgreSqlProvider_DeveCriarInstanciasIndependentes()
    {
        var provider = new PostgreSqlProvider();

        using var first =
            provider.CreateConnection(
                PostgreSqlConnectionString);

        using var second =
            provider.CreateConnection(
                PostgreSqlConnectionString);

        Assert.NotSame(first, second);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("   ")]
    public void SqlServerProvider_DeveRejeitarStringInvalida(
        string? connectionString)
    {
        var provider = new SqlServerProvider();

        Assert.ThrowsAny<ArgumentException>(() =>
            provider.CreateConnection(connectionString!));
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("   ")]
    public void PostgreSqlProvider_DeveRejeitarStringInvalida(
        string? connectionString)
    {
        var provider = new PostgreSqlProvider();

        Assert.ThrowsAny<ArgumentException>(() =>
            provider.CreateConnection(connectionString!));
    }
}
