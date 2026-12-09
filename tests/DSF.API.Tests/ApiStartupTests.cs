using System.Net;
using System.Text.Json;
using DSF.Core.Application.Persistence.Abstractions;
using DSF.Core.Infrastructure.Security.Credentials;
using DSF.Core.Infrastructure.Tests.Persistence.Fakes;
using DSF.Core.Infrastructure.Tests.Support;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Logging;
using Xunit;

namespace DSF.API.Tests;

public sealed class ApiStartupTests
{
    [Theory]
    [InlineData("F01", "Development", "SqlServer")]
    [InlineData("F02", "Development", "PostgreSql")]
    [InlineData("F03", "Test", "SqlServer")]
    [InlineData("F04", "Test", "PostgreSql")]
    [InlineData("F05", "Development", "SqlServer", "Environment:Enabled", "false")]
    [InlineData("F06", "Staging", "SqlServer")]
    [InlineData("F07", "Production", "SqlServer")]
    [InlineData("F08", "Unknown", "SqlServer")]
    [InlineData("F09", "Development", "SqlServer", "Database:Provider", "Invalid")]
    [InlineData("F10", "Development", "SqlServer", "Database:Name", "dsf_business_test")]
    [InlineData("F11", "Development", "SqlServer", "Database:Username", "dsf_dev_migrator")]
    [InlineData("F12", "Development", "SqlServer", "Database:ExpectedEnvironmentId", "00000000-0000-0000-0000-000000000000")]
    [InlineData("F13", "Development", "SqlServer")]
    [InlineData("F14", "Development", "SqlServer", "Database:Server", "invalid.invalid")]
    [InlineData("F15", "Development", "PostgreSql", "Database:Port", "5433")]
    [InlineData("F16", "Test", "SqlServer")]
    [InlineData("F17", "Test", "PostgreSql")]
    public async Task Startup(string id, string environment, string provider, string? key = null, string? value = null)
    {
        string suffix = environment == "Test" ? "test" : "dev";
        var settings = new Dictionary<string, string?>
        {
            ["Environment:Name"] = environment,
            ["Environment:Enabled"] = "true",
            ["Database:Provider"] = provider,
            ["Database:Server"] = provider == "SqlServer" ? @".\SQLEXPRESS" : "localhost",
            ["Database:Port"] = provider == "SqlServer" ? null : "5432",
            ["Database:Name"] = $"dsf_business_{suffix}",
            ["Database:Username"] = $"dsf_{suffix}_app",
            ["Database:ExpectedEnvironmentId"] = Guid.NewGuid().ToString("D")
        };
        if (key != null) settings[key] = value;
        var connections = new FakeDatabaseConnectionFactory();
        var credentials = new FakeDatabaseCredentialProvider(id == "F13" ? "" : "fixture");
        var log = new StartupLog();
        if (id is "F16" or "F17") connections.OpenException = new IOException($"Simulated {provider} failure");
        using var root = new WebApplicationFactory<Program>();
        using var host = root.WithWebHostBuilder(builder =>
        {
            builder.UseEnvironment(environment);
            builder.ConfigureAppConfiguration((_, config) => config.AddInMemoryCollection(settings));
            builder.ConfigureTestServices(services =>
            {
                services.RemoveAll<IDatabaseConnectionFactory>();
                services.AddSingleton<IDatabaseConnectionFactory>(connections);
                services.RemoveAll<IDatabaseCredentialProvider>();
                services.AddSingleton<IDatabaseCredentialProvider>(credentials);
                services.AddLogging(logging => logging.ClearProviders());
                services.AddSingleton<ILoggerProvider>(log);
            });
        });
        var previousExitCode = Environment.ExitCode;
        try
        {
            if (id is "F01" or "F02" or "F03" or "F04")
            {
                using var client = host.CreateClient();
                using var response = await client.GetAsync("/", TestContext.Current.CancellationToken);
                Assert.Equal(HttpStatusCode.OK, response.StatusCode);
                using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync(TestContext.Current.CancellationToken));
                Assert.Equal("DSF Business", body.RootElement.GetProperty("aplicacao").GetString());
                Assert.Equal("API", body.RootElement.GetProperty("componente").GetString());
                Assert.Equal("Online", body.RootElement.GetProperty("status").GetString());
                Assert.Equal(1, connections.OpenCalls);
                Assert.True(Assert.IsType<FakeDbConnection>(connections.LastConnection).IsDisposed);
            }
            else if (connections.OpenException is not null)
            {
                var error = Record.Exception(() => { using var client = host.CreateClient(); });
                Assert.NotNull(error);
                Assert.Same(connections.OpenException, error.GetBaseException());
                Assert.Equal(1, connections.OpenCalls);
            }
            else
            {
                Assert.NotNull(Record.Exception(() => { using var client = host.CreateClient(); }));
                Assert.True(log.Blocked);
                var expectedReason = id switch
                {
                    "F05" => "EnvironmentOptions",
                    "F12" => "DatabaseOptions",
                    _ => "StartupValidationException"
                };
                Assert.Equal(expectedReason, log.Reason);
                Assert.Equal(1, Environment.ExitCode);
                Assert.Equal(0, connections.OpenCalls);
                if (id == "F05")
                {
                    Assert.Equal(0, credentials.Calls);
                    await StartupRejectionChecks.VerifyFaultsAsync();
                    await StartupRejectionChecks.VerifyProcessExitAsync();
                }
            }
        }
        finally
        {
            Environment.ExitCode = previousExitCode;
        }
    }

    private sealed class StartupLog : ILoggerProvider, ILogger
    {
        public bool Blocked { get; private set; }
        public string? Reason { get; private set; }
        public ILogger CreateLogger(string categoryName) => this;
        public IDisposable? BeginScope<TState>(TState state) where TState : notnull => null;
        public bool IsEnabled(LogLevel level) => level == LogLevel.Critical;
        public void Dispose() { }
        public void Log<TState>(LogLevel level, EventId eventId, TState state, Exception? error,
            Func<TState, Exception?, string> formatter)
        {
            if (level == LogLevel.Critical && eventId == StartupRejection.Blocked &&
                state is IEnumerable<KeyValuePair<string, object?>> fields)
            {
                Blocked = formatter(state, error).StartsWith("Inicialização bloqueada.", StringComparison.Ordinal);
                Reason = fields.Single(field => field.Key == "Reason").Value as string;
            }
        }
    }
}
