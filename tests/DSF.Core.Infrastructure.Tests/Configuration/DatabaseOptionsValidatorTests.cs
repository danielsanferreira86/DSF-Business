using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Configuration.Validators;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.Configuration;

public sealed class DatabaseOptionsValidatorTests
{
    private readonly DatabaseOptionsValidator _validator =
        new();

    private static DatabaseOptions CreateOptions(
        DatabaseProvider provider = DatabaseProvider.SqlServer,
        string server = @".\SQLEXPRESS",
        string name = "dsf_business_dev",
        string username = "dsf_dev_app",
        int? port = null,
        Guid? environmentId = null,
        int connectionTimeout = 15,
        int commandTimeout = 30)
    {
        return new DatabaseOptions
        {
            Provider = provider,
            Server = server,
            Name = name,
            Username = username,
            Port = port,

            ExpectedEnvironmentId =
                environmentId ?? Guid.NewGuid(),

            Timeouts = new DatabaseTimeoutOptions
            {
                ConnectionTimeoutSeconds = connectionTimeout,
                CommandTimeoutSeconds = commandTimeout
            }
        };
    }

    [Fact]
    public void SqlServer_ValidConfiguration_ShouldSucceed()
    {
        var result = _validator.Validate(
            null,
            CreateOptions());

        Assert.True(result.Succeeded);
    }

    [Fact]
    public void PostgreSql_ValidConfiguration_ShouldSucceed()
    {
        var options = CreateOptions(
            provider: DatabaseProvider.PostgreSql,
            server: "localhost",
            port: 5432);

        Assert.True(
            _validator.Validate(null, options).Succeeded);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(99)]
    public void InvalidProvider_ShouldFail(int provider)
    {
        var options = CreateOptions(
            provider: (DatabaseProvider)provider);

        Assert.True(
            _validator.Validate(null, options).Failed);
    }

    [Theory]
    [InlineData("")]
    [InlineData(" ")]
    public void InvalidServer_ShouldFail(string server)
    {
        var options = CreateOptions(server: server);

        Assert.True(
            _validator.Validate(null, options).Failed);
    }

    [Fact]
    public void EmptyDatabaseName_ShouldFail()
    {
        var options = CreateOptions(name: "");

        Assert.True(
            _validator.Validate(null, options).Failed);
    }

    [Fact]
    public void EmptyUsername_ShouldFail()
    {
        var options = CreateOptions(username: "");

        Assert.True(
            _validator.Validate(null, options).Failed);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(-1)]
    [InlineData(65536)]
    public void InvalidPort_ShouldFail(int port)
    {
        var options = CreateOptions(port: port);

        Assert.True(
            _validator.Validate(null, options).Failed);
    }

    [Fact]
    public void PostgreSql_WithoutPort_ShouldFail()
    {
        var options = CreateOptions(
            provider: DatabaseProvider.PostgreSql,
            server: "localhost");

        Assert.True(
            _validator.Validate(null, options).Failed);
    }

    [Fact]
    public void EmptyEnvironmentId_ShouldFail()
    {
        var options = CreateOptions(
            environmentId: Guid.Empty);

        Assert.True(
            _validator.Validate(null, options).Failed);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(-1)]
    [InlineData(121)]
    public void InvalidConnectionTimeout_ShouldFail(int timeout)
    {
        var options = CreateOptions(
            connectionTimeout: timeout);

        Assert.True(
            _validator.Validate(null, options).Failed);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(-1)]
    [InlineData(601)]
    public void InvalidCommandTimeout_ShouldFail(int timeout)
    {
        var options = CreateOptions(
            commandTimeout: timeout);

        Assert.True(
            _validator.Validate(null, options).Failed);
    }

    [Theory]
    [InlineData(1, 1)]
    [InlineData(120, 600)]
    public void TimeoutBoundaries_ShouldSucceed(
        int connectionTimeout,
        int commandTimeout)
    {
        var options = CreateOptions(
            connectionTimeout: connectionTimeout,
            commandTimeout: commandTimeout);

        Assert.True(
            _validator.Validate(null, options).Succeeded);
    }

    [Fact]
    public void MultipleInvalidSettings_ShouldAccumulateErrors()
    {
        var options = CreateOptions(
            server: "",
            name: "",
            username: "");

        var result = _validator.Validate(null, options);

        Assert.True(result.Failed);
        Assert.NotNull(result.Failures);
        Assert.True(result.Failures.Count() >= 3);
    }
}
