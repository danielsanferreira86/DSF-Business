using System.Data;
using System.Data.Common;
using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Persistence.Validation;
using DSF.Core.Infrastructure.Tests.Persistence.Fakes;
using Microsoft.Data.SqlClient;
using Npgsql;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.Persistence.Validation;

public sealed class DatabaseEnvironmentValidatorTests
{
    private readonly DatabaseOptions _options;

    private readonly FakeDatabaseEnvironmentIdentityReader
        _reader = new();

    private readonly DatabaseEnvironmentValidator _validator;

    public DatabaseEnvironmentValidatorTests()
    {
        _options = CreateOptions(
            DatabaseProvider.SqlServer,
            Guid.NewGuid());

        _reader.Identities =
        [
            CreateIdentity(_options)
        ];

        _validator = new DatabaseEnvironmentValidator(_reader);
    }

    // EV01 e EV02 - Identidade valida

    [Theory]
    [InlineData(DatabaseProvider.SqlServer)]
    [InlineData(DatabaseProvider.PostgreSql)]
    public async Task ValidateAsync_DeveAceitarIdentidadeValida(
        DatabaseProvider provider)
    {
        var options = CreateOptions(
            provider,
            Guid.NewGuid());

        _reader.Identities =
        [
            CreateIdentity(options)
        ];

        await using var connection = CreateOpenConnection();

        using var cancellation = new CancellationTokenSource();

        await _validator.ValidateAsync(
            connection,
            options,
            cancellation.Token);

        Assert.Equal(1, _reader.ReadCalls);

        Assert.Same(
            connection,
            _reader.LastConnection);

        Assert.Same(
            options,
            _reader.LastOptions);

        Assert.Equal(
            cancellation.Token,
            _reader.LastCancellationToken);

        Assert.Equal(
            ConnectionState.Open,
            connection.State);

        Assert.False(connection.IsDisposed);
    }

    // EV03 - Conexao fechada

    [Fact]
    public async Task ValidateAsync_DeveRejeitarConexaoFechada()
    {
        await using var connection = new FakeDbConnection();

        var exception =
            await Assert.ThrowsAsync<DatabaseEnvironmentException>(
                () => _validator.ValidateAsync(
                    connection,
                    _options, TestContext.Current.CancellationToken));

        Assert.Equal("DBENV001", exception.Code);
        Assert.Equal(0, _reader.ReadCalls);
    }

    // EV04 - Provedor incompativel

    [Fact]
    public async Task IdentityReader_DeveRejeitarProvedorIncompativel()
    {
        var reader = new DatabaseEnvironmentIdentityReader();

        using var connection = new NpgsqlConnection();

        var exception =
            await Assert.ThrowsAsync<DatabaseEnvironmentException>(
                () => reader.ReadAsync(
                    connection,
                    _options, TestContext.Current.CancellationToken));

        Assert.Equal("DBENV002", exception.Code);
        Assert.Equal(ConnectionState.Closed, connection.State);
    }

    // EV05 - UUID esperado vazio

    [Fact]
    public async Task ValidateAsync_DeveRejeitarUuidEsperadoVazio()
    {
        var options = CreateOptions(
            DatabaseProvider.SqlServer,
            Guid.Empty);

        await using var connection = CreateOpenConnection();

        var exception =
            await Assert.ThrowsAsync<DatabaseEnvironmentException>(
                () => _validator.ValidateAsync(
                    connection,
                    options, TestContext.Current.CancellationToken));

        Assert.Equal("DBENV003", exception.Code);
        Assert.Equal(0, _reader.ReadCalls);
    }

    // EV06 - Identidade inexistente

    [Fact]
    public async Task ValidateAsync_DeveRejeitarIdentidadeInexistente()
    {
        _reader.Identities = [];

        await AssertRejectedAsync("DBENV004");
    }

    // EV07 - Multiplas identidades

    [Fact]
    public async Task ValidateAsync_DeveRejeitarMultiplasIdentidades()
    {
        _reader.Identities =
        [
            CreateIdentity(_options),
            CreateIdentity(_options)
        ];

        await AssertRejectedAsync("DBENV005");
    }

    // EV08 - Identificador invalido

    [Fact]
    public async Task ValidateAsync_DeveRejeitarIdentificadorInvalido()
    {
        var identity = CreateIdentity(_options);

        identity.Id = 2;

        _reader.Identities = [identity];

        await AssertRejectedAsync("DBENV006");
    }

    // EV09 - UUID persistente vazio

    [Fact]
    public async Task ValidateAsync_DeveRejeitarUuidPersistenteVazio()
    {
        var identity = CreateIdentity(_options);

        identity.Uuid = Guid.Empty;

        _reader.Identities = [identity];

        await AssertRejectedAsync("DBENV007");
    }

    // EV10 - UUID divergente

    [Fact]
    public async Task ValidateAsync_DeveRejeitarUuidDivergente()
    {
        var identity = CreateIdentity(_options);

        identity.Uuid = Guid.NewGuid();

        _reader.Identities = [identity];

        await AssertRejectedAsync("DBENV008");
    }

    // EV11 - Banco incorreto

    [Fact]
    public async Task ValidateAsync_DeveRejeitarBancoIncorreto()
    {
        var identity = CreateIdentity(_options);

        identity.Banco = "dsf_business_dev";

        _reader.Identities = [identity];

        await AssertRejectedAsync("DBENV009");
    }

    // EV12 - Identidade autenticada incorreta

    [Fact]
    public async Task ValidateAsync_DeveRejeitarIdentidadeAutenticada()
    {
        var identity = CreateIdentity(_options);

        identity.IdentidadeAutenticada = "dsf_test_migrator";

        _reader.Identities = [identity];

        await AssertRejectedAsync("DBENV010");
    }

    // EV13 - Identidade efetiva incorreta

    [Fact]
    public async Task ValidateAsync_DeveRejeitarIdentidadeEfetiva()
    {
        var identity = CreateIdentity(_options);

        identity.IdentidadeEfetiva = "dsf_test_migrator";

        _reader.Identities = [identity];

        await AssertRejectedAsync("DBENV011");
    }

    // EV14 - Falha na leitura

    [Fact]
    public async Task ValidateAsync_DeveSanitizarFalhaDeLeitura()
    {
        const string sensitiveMessage =
            "Password=SenhaFicticia123;";

        _reader.ReadException =
            new SimulatedDbException(sensitiveMessage);

        await using var connection = CreateOpenConnection();

        var exception =
            await Assert.ThrowsAsync<DatabaseEnvironmentException>(
                () => _validator.ValidateAsync(
                    connection,
                    _options, TestContext.Current.CancellationToken));

        Assert.Equal("DBENV012", exception.Code);

        Assert.DoesNotContain(
            sensitiveMessage,
            exception.ToString());

        Assert.Null(exception.InnerException);
        Assert.Equal(1, _reader.ReadCalls);
    }

    // EV15 - Cancelamento inicial

    [Fact]
    public async Task ValidateAsync_DeveRespeitarCancelamentoInicial()
    {
        using var cancellation = new CancellationTokenSource();

        cancellation.Cancel();

        await using var connection = CreateOpenConnection();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => _validator.ValidateAsync(
                connection,
                _options,
                cancellation.Token));

        Assert.Equal(0, _reader.ReadCalls);
    }

    // EV16 - Cancelamento durante a leitura

    [Fact]
    public async Task ValidateAsync_DeveRespeitarCancelamentoNaLeitura()
    {
        using var cancellation = new CancellationTokenSource();

        _reader.OnReadAsync = token =>
        {
            cancellation.Cancel();

            token.ThrowIfCancellationRequested();

            return Task.CompletedTask;
        };

        await using var connection = CreateOpenConnection();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => _validator.ValidateAsync(
                connection,
                _options,
                cancellation.Token));

        Assert.Equal(1, _reader.ReadCalls);

        Assert.Equal(
            cancellation.Token,
            _reader.LastCancellationToken);
    }

    // EV17 - Cancelamento apos a leitura

    [Fact]
    public async Task ValidateAsync_DeveRespeitarCancelamentoFinal()
    {
        using var cancellation = new CancellationTokenSource();

        _reader.OnReadAsync = _ =>
        {
            cancellation.Cancel();

            return Task.CompletedTask;
        };

        await using var connection = CreateOpenConnection();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => _validator.ValidateAsync(
                connection,
                _options,
                cancellation.Token));

        Assert.Equal(1, _reader.ReadCalls);
    }

    // EV18 - Comparacao ordinal do banco

    [Fact]
    public async Task ValidateAsync_DeveRejeitarBancoComCaixaDiferente()
    {
        var identity = CreateIdentity(_options);

        identity.Banco = _options.Name.ToUpperInvariant();

        _reader.Identities = [identity];

        await AssertRejectedAsync("DBENV009");
    }

    // EV19 - Comparacao ordinal da identidade autenticada

    [Fact]
    public async Task ValidateAsync_DeveRejeitarUsuarioComCaixaDiferente()
    {
        var identity = CreateIdentity(_options);

        identity.IdentidadeAutenticada =
            _options.Username.ToUpperInvariant();

        _reader.Identities = [identity];

        await AssertRejectedAsync("DBENV010");
    }

    // EV20 - Comparacao ordinal da identidade efetiva

    [Fact]
    public async Task ValidateAsync_DeveRejeitarIdentidadeEfetivaComCaixaDiferente()
    {
        var identity = CreateIdentity(_options);

        identity.IdentidadeEfetiva =
            _options.Username.ToUpperInvariant();

        _reader.Identities = [identity];

        await AssertRejectedAsync("DBENV011");
    }

    // EV21 - Provedor incompativel no sentido inverso

    [Fact]
    public async Task IdentityReader_DeveRejeitarSqlServerParaPostgreSql()
    {
        var reader = new DatabaseEnvironmentIdentityReader();

        var options = CreateOptions(
            DatabaseProvider.PostgreSql,
            Guid.NewGuid());

        using var connection = new SqlConnection();

        var exception =
            await Assert.ThrowsAsync<DatabaseEnvironmentException>(
                () => reader.ReadAsync(
                    connection,
                    options, TestContext.Current.CancellationToken));

        Assert.Equal("DBENV002", exception.Code);
        Assert.Equal(ConnectionState.Closed, connection.State);
    }

    // EV22 - Cancelamento associado a falha do driver

    [Fact]
    public async Task ValidateAsync_DevePriorizarCancelamentoSobreFalhaDeLeitura()
    {
        using var cancellation = new CancellationTokenSource();

        _reader.OnReadAsync = _ =>
        {
            cancellation.Cancel();

            throw new SimulatedDbException(
                "Falha simulada do driver.");
        };

        await using var connection = CreateOpenConnection();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => _validator.ValidateAsync(
                connection,
                _options,
                cancellation.Token));

        Assert.Equal(1, _reader.ReadCalls);
    }

    private async Task AssertRejectedAsync(string expectedCode)
    {
        await using var connection = CreateOpenConnection();

        var exception =
            await Assert.ThrowsAsync<DatabaseEnvironmentException>(
                () => _validator.ValidateAsync(
                    connection,
                    _options));

        Assert.Equal(expectedCode, exception.Code);
        Assert.Equal(1, _reader.ReadCalls);

        Assert.Equal(
            ConnectionState.Open,
            connection.State);

        Assert.False(connection.IsDisposed);
    }

    private static FakeDbConnection CreateOpenConnection()
    {
        var connection = new FakeDbConnection();

        connection.SetState(ConnectionState.Open);

        return connection;
    }

    private static DatabaseEnvironmentIdentity CreateIdentity(
        DatabaseOptions options)
    {
        return new DatabaseEnvironmentIdentity
        {
            Id = 1,
            Uuid = options.ExpectedEnvironmentId,
            Banco = options.Name,
            IdentidadeAutenticada = options.Username,
            IdentidadeEfetiva = options.Username
        };
    }

    private static DatabaseOptions CreateOptions(
        DatabaseProvider provider,
        Guid environmentId)
    {
        return new DatabaseOptions
        {
            Provider = provider,

            Server = provider == DatabaseProvider.SqlServer
                ? @".\SQLEXPRESS"
                : "localhost",

            Port = provider == DatabaseProvider.PostgreSql
                ? 5432
                : null,

            Name = "dsf_business_test",
            Username = "dsf_test_app",
            ExpectedEnvironmentId = environmentId,

            Timeouts = new DatabaseTimeoutOptions
            {
                ConnectionTimeoutSeconds = 15,
                CommandTimeoutSeconds = 30
            }
        };
    }

    private sealed class SimulatedDbException : DbException
    {
        public SimulatedDbException(string message)
            : base(message)
        {
        }
    }
}
