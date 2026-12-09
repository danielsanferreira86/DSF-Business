using System.Data;
using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Persistence.Connections;
using DSF.Core.Infrastructure.Persistence.ConnectionStrings;
using DSF.Core.Infrastructure.Persistence.Providers;
using DSF.Core.Infrastructure.Persistence.Validation;
using DSF.Core.Infrastructure.Tests.Persistence.Fakes;
using Microsoft.Extensions.Options;
using Xunit;

namespace DSF.Core.Infrastructure.Tests.Persistence.Connections;

public sealed class DatabaseConnectionFactoryTests
{
    private readonly DatabaseOptions _options;

    private readonly FakeDatabaseCredentialProvider
        _credentialProvider = new();

    private readonly FakeDatabaseProvider _sqlServerProvider =
        new(DatabaseProvider.SqlServer);

    private readonly FakeDatabaseProvider _postgreSqlProvider =
        new(DatabaseProvider.PostgreSql);

    private readonly FakeConnectionStringFactory _sqlServerFactory =
        new(DatabaseProvider.SqlServer);

    private readonly FakeConnectionStringFactory _postgreSqlFactory =
        new(DatabaseProvider.PostgreSql);

    private readonly FakeDatabaseEnvironmentValidator
        _environmentValidator = new();

    public DatabaseConnectionFactoryTests()
    {
        _options = CreateOptions(DatabaseProvider.SqlServer);
    }

    // CF01 e CF02 - Selecao do provedor

    [Theory]
    [InlineData(DatabaseProvider.SqlServer)]
    [InlineData(DatabaseProvider.PostgreSql)]
    public async Task OpenConnectionAsync_DeveSelecionarProvedorCorreto(
        DatabaseProvider provider)
    {
        var factory = CreateFactory(
            options: CreateOptions(provider));

        await using var connection =
            await factory.OpenConnectionAsync(TestContext.Current.CancellationToken);

        Assert.Equal(ConnectionState.Open, connection.State);

        if (provider == DatabaseProvider.SqlServer)
        {
            Assert.Equal(1, _sqlServerProvider.CreateCalls);
            Assert.Equal(1, _sqlServerFactory.CreateCalls);

            Assert.Equal(0, _postgreSqlProvider.CreateCalls);
            Assert.Equal(0, _postgreSqlFactory.CreateCalls);
        } else
        {
            Assert.Equal(0, _sqlServerProvider.CreateCalls);
            Assert.Equal(0, _sqlServerFactory.CreateCalls);

            Assert.Equal(1, _postgreSqlProvider.CreateCalls);
            Assert.Equal(1, _postgreSqlFactory.CreateCalls);
        }
    }

    // CF03 - Provedor inexistente

    [Fact]
    public void Constructor_DeveRejeitarProvedorInexistente()
    {
        Assert.Throws<InvalidOperationException>(() =>
            CreateFactory(
                providers: [_postgreSqlProvider]));
    }

    // CF04 - Provedor duplicado

    [Fact]
    public void Constructor_DeveRejeitarProvedorDuplicado()
    {
        var duplicate =
            new FakeDatabaseProvider(
                DatabaseProvider.SqlServer);

        Assert.Throws<InvalidOperationException>(() =>
            CreateFactory(
                providers:
                [
                    _sqlServerProvider,
                    duplicate
                ]));
    }

    // CF05 - ConnectionStringFactory inexistente

    [Fact]
    public void Constructor_DeveRejeitarStringFactoryInexistente()
    {
        Assert.Throws<InvalidOperationException>(() =>
            CreateFactory(
                stringFactories: [_postgreSqlFactory]));
    }

    // CF06 - ConnectionStringFactory duplicada

    [Fact]
    public void Constructor_DeveRejeitarStringFactoryDuplicada()
    {
        var duplicate =
            new FakeConnectionStringFactory(
                DatabaseProvider.SqlServer);

        Assert.Throws<InvalidOperationException>(() =>
            CreateFactory(
                stringFactories:
                [
                    _sqlServerFactory,
                    duplicate
                ]));
    }

    // CF07 - Falha na obtencao da credencial

    [Fact]
    public async Task OpenConnectionAsync_DevePropagarFalhaDeCredencial()
    {
        var expectedException =
            new InvalidOperationException(
                "Falha simulada de credencial.");

        _credentialProvider.CredentialException =
            expectedException;

        var factory = CreateFactory();

        var exception =
            await Assert.ThrowsAsync<InvalidOperationException>(
                () => factory.OpenConnectionAsync(TestContext.Current.CancellationToken));

        Assert.Same(expectedException, exception);

        Assert.Equal(1, _credentialProvider.GetPasswordCalls);
        Assert.Equal(0, _sqlServerFactory.CreateCalls);
        Assert.Equal(0, _sqlServerProvider.CreateCalls);
        Assert.Equal(0, _environmentValidator.ValidateCalls);
    }

    // CF08 - Ordem de abertura e validacao

    [Fact]
    public async Task OpenConnectionAsync_DeveValidarAposAbertura()
    {
        var fakeConnection = new FakeDbConnection();

        _sqlServerProvider.ConnectionFactory =
            () => fakeConnection;

        var factory = CreateFactory();

        await using var connection =
            await factory.OpenConnectionAsync(TestContext.Current.CancellationToken);

        Assert.Equal(1, fakeConnection.OpenCalls);
        Assert.Equal(1, _environmentValidator.ValidateCalls);

        Assert.Equal(
            ConnectionState.Open,
            _environmentValidator.StateAtValidation);

        Assert.Same(
            fakeConnection,
            _environmentValidator.LastConnection);

        Assert.Same(
            _options,
            _environmentValidator.LastOptions);

        Assert.Same(
            _options,
            _sqlServerFactory.LastOptions);

        Assert.Equal(
            _credentialProvider.Password,
            _sqlServerFactory.LastPassword);

        Assert.Equal(
            _sqlServerFactory.ConnectionString,
            _sqlServerProvider.LastConnectionString);
    }

    // CF09 - Falha na abertura

    [Fact]
    public async Task OpenConnectionAsync_DeveDescartarAoFalharAbertura()
    {
        var expectedException =
            new InvalidOperationException(
                "Falha simulada de abertura.");

        var fakeConnection = new FakeDbConnection
        {
            OpenException = expectedException
        };

        _sqlServerProvider.ConnectionFactory =
            () => fakeConnection;

        var factory = CreateFactory();

        var exception =
            await Assert.ThrowsAsync<InvalidOperationException>(
                () => factory.OpenConnectionAsync(TestContext.Current.CancellationToken));

        Assert.Same(expectedException, exception);

        Assert.True(fakeConnection.IsDisposed);
        Assert.Equal(1, fakeConnection.DisposeCalls);
        Assert.Equal(0, _environmentValidator.ValidateCalls);
    }

    // CF10 - Falha na validacao

    [Fact]
    public async Task OpenConnectionAsync_DeveDescartarAoFalharValidacao()
    {
        var expectedException =
            new DatabaseEnvironmentException(
                "DBENV008",
                "Identidade divergente.");

        var fakeConnection = new FakeDbConnection();

        _sqlServerProvider.ConnectionFactory =
            () => fakeConnection;

        _environmentValidator.ValidationException =
            expectedException;

        var factory = CreateFactory();

        var exception =
            await Assert.ThrowsAsync<DatabaseEnvironmentException>(
                () => factory.OpenConnectionAsync(TestContext.Current.CancellationToken));

        Assert.Same(expectedException, exception);
        Assert.Equal("DBENV008", exception.Code);

        Assert.True(fakeConnection.IsDisposed);
        Assert.Equal(1, fakeConnection.DisposeCalls);
        Assert.Equal(1, _environmentValidator.ValidateCalls);
    }

    // CF11 - Cancelamento antes da abertura

    [Fact]
    public async Task OpenConnectionAsync_DeveRespeitarCancelamentoInicial()
    {
        using var cancellation = new CancellationTokenSource();

        cancellation.Cancel();

        var factory = CreateFactory();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => factory.OpenConnectionAsync(
                cancellation.Token));

        Assert.Equal(0, _credentialProvider.GetPasswordCalls);
        Assert.Equal(0, _sqlServerFactory.CreateCalls);
        Assert.Equal(0, _sqlServerProvider.CreateCalls);
        Assert.Equal(0, _environmentValidator.ValidateCalls);
    }

    // CF12 - Cancelamento durante a abertura

    [Fact]
    public async Task OpenConnectionAsync_DeveDescartarAoCancelarAbertura()
    {
        using var cancellation = new CancellationTokenSource();

        var fakeConnection = new FakeDbConnection
        {
            OnOpenAsync = token =>
            {
                cancellation.Cancel();

                token.ThrowIfCancellationRequested();

                return Task.CompletedTask;
            }
        };

        _sqlServerProvider.ConnectionFactory =
            () => fakeConnection;

        var factory = CreateFactory();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => factory.OpenConnectionAsync(
                cancellation.Token));

        Assert.Equal(
            cancellation.Token,
            fakeConnection.LastOpenCancellationToken);

        Assert.True(fakeConnection.IsDisposed);
        Assert.Equal(1, fakeConnection.DisposeCalls);
        Assert.Equal(0, _environmentValidator.ValidateCalls);
    }

    // CF13 - Cancelamento durante a validacao

    [Fact]
    public async Task OpenConnectionAsync_DeveDescartarAoCancelarValidacao()
    {
        using var cancellation = new CancellationTokenSource();

        var fakeConnection = new FakeDbConnection();

        _sqlServerProvider.ConnectionFactory =
            () => fakeConnection;

        _environmentValidator.OnValidateAsync =
            (_, token) =>
            {
                cancellation.Cancel();

                token.ThrowIfCancellationRequested();

                return Task.CompletedTask;
            };

        var factory = CreateFactory();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => factory.OpenConnectionAsync(
                cancellation.Token));

        Assert.Equal(
            cancellation.Token,
            _environmentValidator.LastCancellationToken);

        Assert.True(fakeConnection.IsDisposed);
        Assert.Equal(1, fakeConnection.DisposeCalls);
    }

    // CF14 - Cancelamento apos a validacao

    [Fact]
    public async Task OpenConnectionAsync_DeveRespeitarCancelamentoFinal()
    {
        using var cancellation = new CancellationTokenSource();

        var fakeConnection = new FakeDbConnection();

        _sqlServerProvider.ConnectionFactory =
            () => fakeConnection;

        _environmentValidator.OnValidateAsync =
            (_, _) =>
            {
                cancellation.Cancel();

                return Task.CompletedTask;
            };

        var factory = CreateFactory();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => factory.OpenConnectionAsync(
                cancellation.Token));

        Assert.Equal(1, _environmentValidator.ValidateCalls);
        Assert.True(fakeConnection.IsDisposed);
        Assert.Equal(1, fakeConnection.DisposeCalls);
    }

    // CF15 - Retorno de conexao aberta

    [Fact]
    public async Task OpenConnectionAsync_DeveRetornarConexaoAberta()
    {
        var fakeConnection = new FakeDbConnection();

        _sqlServerProvider.ConnectionFactory =
            () => fakeConnection;

        var factory = CreateFactory();

        var connection =
            await factory.OpenConnectionAsync(TestContext.Current.CancellationToken);

        await using (connection)
        {
            Assert.Same(fakeConnection, connection);

            Assert.Equal(
                ConnectionState.Open,
                connection.State);

            Assert.False(fakeConnection.IsDisposed);
        }

        Assert.True(fakeConnection.IsDisposed);
        Assert.Equal(1, fakeConnection.DisposeCalls);
    }

    // CF16 - Independencia das conexoes

    [Fact]
    public async Task OpenConnectionAsync_DeveRetornarInstanciasIndependentes()
    {
        var factory = CreateFactory();

        await using var first =
            await factory.OpenConnectionAsync(TestContext.Current.CancellationToken);

        await using var second =
            await factory.OpenConnectionAsync(TestContext.Current.CancellationToken);

        Assert.NotSame(first, second);

        Assert.Equal(ConnectionState.Open, first.State);
        Assert.Equal(ConnectionState.Open, second.State);

        Assert.Equal(2, _credentialProvider.GetPasswordCalls);
        Assert.Equal(2, _sqlServerProvider.CreateCalls);
        Assert.Equal(2, _environmentValidator.ValidateCalls);
    }

    // CF17 - Provedor retorna conexao ja aberta

    [Fact]
    public async Task OpenConnectionAsync_DeveRejeitarConexaoJaAberta()
    {
        var fakeConnection = new FakeDbConnection();

        fakeConnection.SetState(ConnectionState.Open);

        _sqlServerProvider.ConnectionFactory =
            () => fakeConnection;

        var factory = CreateFactory();

        await Assert.ThrowsAsync<InvalidOperationException>(
            () => factory.OpenConnectionAsync(TestContext.Current.CancellationToken));

        Assert.Equal(0, fakeConnection.OpenCalls);
        Assert.Equal(0, _environmentValidator.ValidateCalls);

        Assert.True(fakeConnection.IsDisposed);
        Assert.Equal(1, fakeConnection.DisposeCalls);
    }

    // CF18 - Validador fecha a conexao

    [Fact]
    public async Task OpenConnectionAsync_DeveRejeitarConexaoFechadaNaValidacao()
    {
        var fakeConnection = new FakeDbConnection();

        _sqlServerProvider.ConnectionFactory =
            () => fakeConnection;

        _environmentValidator.OnValidateAsync =
            (connection, _) =>
            {
                connection.Close();

                return Task.CompletedTask;
            };

        var factory = CreateFactory();

        await Assert.ThrowsAsync<InvalidOperationException>(
            () => factory.OpenConnectionAsync(TestContext.Current.CancellationToken));

        Assert.Equal(1, _environmentValidator.ValidateCalls);
        Assert.True(fakeConnection.IsDisposed);
        Assert.Equal(1, fakeConnection.DisposeCalls);
    }

    private DatabaseConnectionFactory CreateFactory(
        DatabaseOptions? options = null,
        IEnumerable<IDatabaseProvider>? providers = null,
        IEnumerable<IDatabaseConnectionStringFactory>?
            stringFactories = null)
    {
        return new DatabaseConnectionFactory(
            Options.Create(options ?? _options),
            _credentialProvider,
            providers ??
            [
                _sqlServerProvider,
                _postgreSqlProvider
            ],
            stringFactories ??
            [
                _sqlServerFactory,
                _postgreSqlFactory
            ],
            _environmentValidator);
    }

    private static DatabaseOptions CreateOptions(
        DatabaseProvider provider)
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

            ExpectedEnvironmentId = Guid.NewGuid(),

            Timeouts = new DatabaseTimeoutOptions
            {
                ConnectionTimeoutSeconds = 15,
                CommandTimeoutSeconds = 30
            }
        };
    }
}
