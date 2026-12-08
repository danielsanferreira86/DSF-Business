using DSF.Core.Infrastructure.Security.Credentials;
using DSF.Core.Infrastructure.Security.Exceptions;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.Security;

[CollectionDefinition(
    "ProcessEnvironment",
    DisableParallelization = true)]
public sealed class ProcessEnvironmentCollection
{
}

[Collection("ProcessEnvironment")]
public sealed class EnvironmentDatabaseCredentialProviderTests
    : IDisposable
{
    private const string VariableName =
        EnvironmentDatabaseCredentialProvider
            .PasswordVariableName;

    private readonly string? _originalValue;

    private readonly EnvironmentDatabaseCredentialProvider
        _provider = new();

    public EnvironmentDatabaseCredentialProviderTests()
    {
        _originalValue =
            Environment.GetEnvironmentVariable(
                VariableName,
                EnvironmentVariableTarget.Process);
    }

    private static void SetPassword(string? password)
    {
        Environment.SetEnvironmentVariable(
            VariableName,
            password,
            EnvironmentVariableTarget.Process);
    }

    [Fact]
    public void AvailablePassword_ShouldBeReturned()
    {
        SetPassword("synthetic-password");

        Assert.Equal(
            "synthetic-password",
            _provider.GetPassword());
    }

    [Fact]
    public void PasswordWithSpaces_ShouldBePreserved()
    {
        SetPassword(" synthetic-password ");

        Assert.Equal(
            " synthetic-password ",
            _provider.GetPassword());
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData(" ")]
    [InlineData("   ")]
    public void InvalidPassword_ShouldThrow(
        string? password)
    {
        SetPassword(password);

        Assert.Throws<DatabaseCredentialException>(
            () => _provider.GetPassword());
    }

    [Fact]
    public void MissingPassword_ShouldReturnSafeMessage()
    {
        SetPassword(null);

        var exception =
            Assert.Throws<DatabaseCredentialException>(
                () => _provider.GetPassword());

        Assert.Equal(
            "A credencial de banco de dados não foi disponibilizada.",
            exception.Message);
    }

    public void Dispose()
    {
        SetPassword(_originalValue);
    }
}
