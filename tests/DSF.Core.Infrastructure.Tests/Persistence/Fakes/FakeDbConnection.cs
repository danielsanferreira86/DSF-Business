using System.Data;
using System.Data.Common;
using System.Diagnostics.CodeAnalysis;

namespace DSF.Core.Infrastructure.Tests.Persistence.Fakes;

internal sealed class FakeDbConnection : DbConnection
{
    private ConnectionState _state = ConnectionState.Closed;
    private string _connectionString = string.Empty;

    public int OpenCalls { get; private set; }
    public int CloseCalls { get; private set; }
    public int DisposeCalls { get; private set; }

    public bool IsDisposed => DisposeCalls > 0;

    public Exception? OpenException { get; set; }

    public Func<CancellationToken, Task>? OnOpenAsync { get; set; }

    public CancellationToken LastOpenCancellationToken
    {
        get;
        private set;
    }

    [AllowNull]
    public override string ConnectionString
    {
        get => _connectionString;
        set => _connectionString = value ?? string.Empty;
    }

    public override string Database => "dsf_business_test";

    public override string DataSource => "FakeDataSource";

    public override string ServerVersion => "1.0";

    public override ConnectionState State => _state;

    public override void Open()
    {
        OpenAsync(CancellationToken.None)
            .GetAwaiter()
            .GetResult();
    }

    public override async Task OpenAsync(
        CancellationToken cancellationToken)
    {
        OpenCalls++;

        LastOpenCancellationToken = cancellationToken;

        cancellationToken.ThrowIfCancellationRequested();

        if (OpenException is not null)
        {
            throw OpenException;
        }

        if (OnOpenAsync is not null)
        {
            await OnOpenAsync(cancellationToken);
        }

        cancellationToken.ThrowIfCancellationRequested();

        _state = ConnectionState.Open;
    }

    public override void Close()
    {
        CloseCalls++;

        _state = ConnectionState.Closed;
    }

    public void SetState(ConnectionState state)
    {
        _state = state;
    }

    public override void ChangeDatabase(string databaseName)
    {
        throw new NotSupportedException();
    }

    protected override DbTransaction BeginDbTransaction(
        IsolationLevel isolationLevel)
    {
        throw new NotSupportedException();
    }

    protected override DbCommand CreateDbCommand()
    {
        throw new NotSupportedException();
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing)
        {
            DisposeCalls++;

            _state = ConnectionState.Closed;
        }

        base.Dispose(disposing);
    }

    public override ValueTask DisposeAsync()
    {
        Dispose();

        return ValueTask.CompletedTask;
    }
}
