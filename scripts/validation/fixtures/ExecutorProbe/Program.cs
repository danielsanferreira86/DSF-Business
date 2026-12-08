using System.Net;
using System.Security.Cryptography;
using System.Text;

// The launcher contract includes the DLL filename. Only this fixture is staged under that name.
static string? Variable(string name) => Environment.GetEnvironmentVariable(name);
static bool Matches(string name, string expected) => Variable(name) == expected;

var run = Variable("PROBE_RUN");
var scenario = Variable("PROBE_CASE");
if (!Guid.TryParseExact(run, "N", out _) || scenario is not { Length: 4 } ||
    !scenario.StartsWith("EX", StringComparison.Ordinal) || !int.TryParse(scenario[2..], out _))
    return 2;

// This witness also detects a short-lived host in rejection cases, before any listener exists.
File.WriteAllText(Path.Combine(AppContext.BaseDirectory, scenario + ".started"), Environment.ProcessId.ToString());
var environment = Variable("PROBE_ENV");
var provider = Variable("PROBE_PROVIDER");
var port = Variable("PROBE_PORT");
var suffix = environment == "Test" ? "test" : "dev";
var name = environment == "Test" ? "Test" : "Development";
var sql = provider == "SqlServer";
var password = Variable("DSF_DATABASE_PASSWORD") ?? "";
var digest = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(password)));

if (environment is not ("Dev" or "Test") || provider is not ("SqlServer" or "PostgreSql") ||
    !int.TryParse(port, out var httpPort) || httpPort is < 1024 or > 65535 ||
    !args.SequenceEqual(new[] { "--urls", $"http://127.0.0.1:{port}" }) ||
    !Matches("ASPNETCORE_ENVIRONMENT", name) || !Matches("DOTNET_ENVIRONMENT", name) ||
    !Matches("Environment__Name", name) || !Matches("Environment__Enabled", "true") ||
    !Matches("Database__Provider", provider) || !Matches("Database__Name", $"dsf_business_{suffix}") ||
    !Matches("Database__Username", $"dsf_{suffix}_app") ||
    !Matches("Database__Server", sql ? @".\SQLEXPRESS" : "localhost") ||
    Variable("Database__Port") != (sql ? null : "5432") ||
    !Guid.TryParseExact(Variable("PROBE_ID"), "D", out var identity) || identity == Guid.Empty ||
    !Matches("Database__ExpectedEnvironmentId", identity.ToString("D")) ||
    password.Length == 0 || !Matches("PROBE_DIGEST", digest))
    return 3;

var builder = WebApplication.CreateSlimBuilder();
builder.Logging.ClearProviders();
builder.WebHost.ConfigureKestrel(options => options.Listen(IPAddress.Loopback, httpPort));
var app = builder.Build();
app.MapGet("/", () => new { aplicacao = "DSF Business", componente = "API", status = "Online",
    run, scenario, pid = Environment.ProcessId });
await app.RunAsync();
return 0;
