using System.Diagnostics;
using DSF.Core.Infrastructure.Configuration.Options;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Xunit;

namespace DSF.API.Tests;

internal static class StartupRejectionChecks
{
    // Executados dentro de F05 para preservar as 17 identidades públicas do executor.
    internal static async Task VerifyFaultsAsync()
    {
        await VerifyFailureAsync(false, false);
        await VerifyFailureAsync(true, false);
        await VerifyFailureAsync(false, true);
        await VerifyFailureAsync(true, true);
        await VerifyFailureAsync(true, true, failDiagnostics: true);
    }

    private static async Task VerifyFailureAsync(bool failLogging, bool failDisposal, bool failDiagnostics = false)
    {
        var previous = Environment.ExitCode;
        try
        {
            Environment.ExitCode = 0;
            var cause = new OptionsValidationException("", typeof(EnvironmentOptions), ["fixture-private"]);
            using var logger = new FaultProvider(failLogging);
            using var diagnostics = new DiagnosticWriter(failDiagnostics);
            int disposals = 0;
            var result = await StartupRejection.ValidateAsync(
                () => throw cause,
                logger.CreateLogger("Startup"),
                () =>
                {
                    disposals++;
                    return failDisposal
                        ? ValueTask.FromException(new IOException("fixture-private"))
                        : ValueTask.CompletedTask;
                },
                diagnostics);

            Assert.Same(cause, result);
            Assert.Equal(1, Environment.ExitCode);
            Assert.Equal(1, disposals);
            Assert.Equal(1, logger.Calls);
            Assert.Equal(LogLevel.Critical, logger.Level);
            Assert.Equal(1001, logger.Event.Id);
            Assert.Equal("StartupRejected", logger.Event.Name);
            Assert.Null(logger.Exception);
            const string primary = "Inicialização bloqueada. Causa: EnvironmentOptions.";
            Assert.Equal(primary, logger.Message);
            Assert.DoesNotContain("fixture-private", logger.Message!);

            var expected = new List<string>();
            if (failLogging) expected.Add(primary + " Falha no logging.");
            if (failDisposal) expected.Add(primary + " Falha no descarte.");
            Assert.Equal<string?>(expected, diagnostics.Attempts);
            Assert.Equal(failDiagnostics ? "" : string.Concat(expected.Select(line => line + diagnostics.NewLine)),
                diagnostics.ToString());
            Assert.All(diagnostics.Attempts, line => Assert.DoesNotContain("fixture-private", line));
        }
        finally
        {
            Environment.ExitCode = previous;
        }

        Assert.Equal(previous, Environment.ExitCode);
    }

    private sealed class DiagnosticWriter(bool fail) : StringWriter
    {
        public List<string?> Attempts { get; } = [];

        public override void WriteLine(string? value)
        {
            Attempts.Add(value);
            if (fail) throw new IOException("Canal secundário indisponível.");
            base.WriteLine(value);
        }
    }

    private sealed class FaultProvider(bool fail) : ILoggerProvider, ILogger
    {
        public int Calls { get; private set; }
        public LogLevel Level { get; private set; }
        public EventId Event { get; private set; }
        public Exception? Exception { get; private set; }
        public string? Message { get; private set; }
        public ILogger CreateLogger(string categoryName) => this;
        public IDisposable? BeginScope<TState>(TState state) where TState : notnull => null;
        public bool IsEnabled(LogLevel level) => true;
        public void Dispose() { }

        public void Log<TState>(LogLevel level, EventId id, TState state,
            Exception? exception, Func<TState, Exception?, string> formatter)
        {
            Calls++;
            Level = level;
            Event = id;
            Exception = exception;
            Message = formatter(state, exception);
            if (fail) throw new IOException("fixture-private");
        }
    }

    internal static async Task VerifyProcessExitAsync()
    {
        var dir = Directory.CreateTempSubdirectory("dsf-f05-");
        var failures = new List<Exception>();
        Process? child = null;
        try
        {
            var appHost = OperatingSystem.IsWindows() ? "DSF.API.exe" : "DSF.API";
            var start = new ProcessStartInfo(Path.Combine(AppContext.BaseDirectory, appHost))
            {
                WorkingDirectory = dir.FullName,
                UseShellExecute = false,
                RedirectStandardError = true,
                RedirectStandardOutput = true
            };
            start.Environment.Clear();
            if (OperatingSystem.IsWindows())
                start.Environment["SystemRoot"] = Environment.GetFolderPath(Environment.SpecialFolder.Windows);
            start.Environment["DOTNET_ENVIRONMENT"] = "Test";
            start.Environment["Environment__Name"] = "Test";
            start.Environment["Environment__Enabled"] = "false";
            start.Environment["Logging__EventLog__LogLevel__Default"] = "None";
            // Endpoint local inválido mesmo que uma regressão ultrapasse a validação.
            start.Environment["Database__Server"] = "invalid.invalid";

            child = Process.Start(start) ?? throw new InvalidOperationException("Falha ao iniciar a API.");
            using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(30));
            var stdout = child.StandardOutput.ReadToEndAsync(timeout.Token);
            var stderr = child.StandardError.ReadToEndAsync(timeout.Token);
            await child.WaitForExitAsync(timeout.Token);
            var diagnostic = await stdout + await stderr;
            Assert.Equal(1, child.ExitCode);
            Assert.Contains("Inicialização bloqueada. Causa: EnvironmentOptions.", diagnostic);
        }
        catch (Exception error)
        {
            failures.Add(error);
        }
        finally
        {
            if (child is not null)
            {
                try
                {
                    await StopChildAsync(child);
                }
                catch (Exception error)
                {
                    failures.Add(new InvalidOperationException("Falha ao encerrar a árvore do processo de teste.", error));
                }

                try
                {
                    child.Dispose();
                }
                catch (Exception error)
                {
                    failures.Add(new InvalidOperationException("Falha ao liberar o processo de teste.", error));
                }
            }

            try
            {
                dir.Delete(recursive: true);
            }
            catch (Exception error)
            {
                failures.Add(new IOException($"Falha ao remover o diretório temporário {dir.FullName}.", error));
            }
        }

        if (failures.Count == 1)
            System.Runtime.ExceptionServices.ExceptionDispatchInfo.Capture(failures[0]).Throw();
        if (failures.Count > 1)
            throw new AggregateException("Falhas durante o teste ou a limpeza, em ordem de ocorrência.", failures);
    }

    private static async Task StopChildAsync(Process child)
    {
        if (child.HasExited) return;

        try
        {
            child.Kill(entireProcessTree: true);
        }
        catch (InvalidOperationException) when (child.HasExited)
        {
            return;
        }
        catch (System.ComponentModel.Win32Exception) when (child.HasExited)
        {
            return;
        }

        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(5));
        await child.WaitForExitAsync(timeout.Token);
    }
}
