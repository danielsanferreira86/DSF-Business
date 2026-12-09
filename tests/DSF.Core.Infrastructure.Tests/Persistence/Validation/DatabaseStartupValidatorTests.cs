using DSF.Core.Infrastructure.Persistence.Validation;
using DSF.Core.Infrastructure.Tests.Persistence.Fakes;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.Persistence.Validation;

public sealed class DatabaseStartupValidatorTests
{
    private readonly FakeDatabaseConnectionFactory
        _connectionFactory = new();

    // IN01 - Inicializacao bem-sucedida

    [Fact]
    public async Task ValidateAsync_DeveSolicitarEDescartarConexao()
    {
        var validator = new DatabaseStartupValidator(
            _connectionFactory);

        using var cancellation = new CancellationTokenSource();

        await validator.ValidateAsync(
            cancellation.Token);

        Assert.Equal(
            1,
            _connectionFactory.OpenCalls);

        Assert.Equal(
            cancellation.Token,
            _connectionFactory.LastCancellationToken);

        var connection = Assert.IsType<FakeDbConnection>(
            _connectionFactory.LastConnection);

        Assert.True(connection.IsDisposed);
        Assert.Equal(1, connection.DisposeCalls);
    }

    // IN02 - Falha na abertura da conexao

    [Fact]
    public async Task ValidateAsync_DevePropagarFalhaDeConexao()
    {
        var expectedException =
            new InvalidOperationException(
                "Falha simulada na abertura da conexao.");

        _connectionFactory.OpenException =
            expectedException;

        var validator = new DatabaseStartupValidator(
            _connectionFactory);

        var exception =
            await Assert.ThrowsAsync<InvalidOperationException>(
                () => validator.ValidateAsync(TestContext.Current.CancellationToken));

        Assert.Same(expectedException, exception);

        Assert.Equal(
            1,
            _connectionFactory.OpenCalls);

        Assert.Null(
            _connectionFactory.LastConnection);
    }

    // IN03 - Falha na identidade persistente

    [Fact]
    public async Task ValidateAsync_DevePropagarFalhaDeIdentidade()
    {
        var expectedException =
            new DatabaseEnvironmentException(
                "DBENV008",
                "Identidade persistente divergente.");

        _connectionFactory.OpenException =
            expectedException;

        var validator = new DatabaseStartupValidator(
            _connectionFactory);

        var exception =
            await Assert.ThrowsAsync<DatabaseEnvironmentException>(
                () => validator.ValidateAsync(TestContext.Current.CancellationToken));

        Assert.Same(expectedException, exception);

        Assert.Equal(
            "DBENV008",
            exception.Code);

        Assert.Equal(
            1,
            _connectionFactory.OpenCalls);
    }

    // IN04 - Cancelamento antes da validacao

    [Fact]
    public async Task ValidateAsync_DeveRespeitarCancelamentoInicial()
    {
        using var cancellation = new CancellationTokenSource();

        cancellation.Cancel();

        var validator = new DatabaseStartupValidator(
            _connectionFactory);

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => validator.ValidateAsync(
                cancellation.Token));

        Assert.Equal(
            0,
            _connectionFactory.OpenCalls);
    }

    // IN05 - Cancelamento durante a abertura

    [Fact]
    public async Task ValidateAsync_DevePropagarCancelamentoDaFactory()
    {
        using var cancellation = new CancellationTokenSource();

        _connectionFactory.OnOpenConnectionAsync =
            token =>
            {
                cancellation.Cancel();

                token.ThrowIfCancellationRequested();

                throw new InvalidOperationException(
                    "Fluxo inesperado.");
            };

        var validator = new DatabaseStartupValidator(
            _connectionFactory);

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => validator.ValidateAsync(
                cancellation.Token));

        Assert.Equal(
            1,
            _connectionFactory.OpenCalls);

        Assert.Equal(
            cancellation.Token,
            _connectionFactory.LastCancellationToken);

        Assert.Null(
            _connectionFactory.LastConnection);
    }

    // IN06 - Cancelamento apos receber a conexao

    [Fact]
    public async Task ValidateAsync_DeveDescartarAoCancelarAposAbertura()
    {
        using var cancellation = new CancellationTokenSource();

        var connection = new FakeDbConnection();

        connection.SetState(
            System.Data.ConnectionState.Open);

        _connectionFactory.OnOpenConnectionAsync =
            _ =>
            {
                cancellation.Cancel();

                return Task.FromResult<
                    System.Data.Common.DbConnection>(
                        connection);
            };

        var validator = new DatabaseStartupValidator(
            _connectionFactory);

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => validator.ValidateAsync(
                cancellation.Token));

        Assert.Equal(
            1,
            _connectionFactory.OpenCalls);

        Assert.True(connection.IsDisposed);

        Assert.Equal(
            1,
            connection.DisposeCalls);
    }
}
