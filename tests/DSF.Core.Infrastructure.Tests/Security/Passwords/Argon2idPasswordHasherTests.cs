using DSF.Core.Infrastructure.Security.Passwords;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.Security.Passwords;

public sealed class Argon2idPasswordHasherTests
{
    private readonly Argon2idPasswordHasher _hasher = new();

    private const string TestPassword =
        "DSF-Senha-Ficticia-2026!";

    [Fact]
    public void HashPassword_DeveGerarHashArgon2id()
    {
        var hash = _hasher.HashPassword(TestPassword);

        Assert.StartsWith("$argon2id$", hash);
        Assert.NotEqual(TestPassword, hash);
    }

    [Fact]
    public void VerifyPassword_DeveAceitarSenhaCorreta()
    {
        var hash = _hasher.HashPassword(TestPassword);

        Assert.True(
            _hasher.VerifyPassword(TestPassword, hash));
    }

    [Fact]
    public void VerifyPassword_DeveRejeitarSenhaIncorreta()
    {
        var hash = _hasher.HashPassword(TestPassword);

        Assert.False(
            _hasher.VerifyPassword("SenhaIncorreta", hash));
    }

    [Fact]
    public void HashPassword_DeveUtilizarSaltIndividual()
    {
        var primeiroHash = _hasher.HashPassword(TestPassword);
        var segundoHash = _hasher.HashPassword(TestPassword);

        Assert.NotEqual(primeiroHash, segundoHash);

        Assert.True(
            _hasher.VerifyPassword(TestPassword, primeiroHash));

        Assert.True(
            _hasher.VerifyPassword(TestPassword, segundoHash));
    }

    [Fact]
    public void HashPassword_DeveRejeitarSenhaVazia()
    {
        Assert.Throws<ArgumentException>(
            () => _hasher.HashPassword(string.Empty));
    }

    [Theory]
    [InlineData("")]
    [InlineData("hash-invalido")]
    [InlineData("$argon2id$invalido")]
    public void VerifyPassword_DeveRejeitarHashInvalido(
        string hash)
    {
        Assert.False(
            _hasher.VerifyPassword(TestPassword, hash));
    }
}
