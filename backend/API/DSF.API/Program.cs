using DSF.Business.Application.DependencyInjection;
using DSF.Business.Infrastructure.DependencyInjection;
using DSF.Core.Application.DependencyInjection;
using DSF.Core.Infrastructure.Configuration.Validation;
using DSF.Core.Infrastructure.DependencyInjection;
using DSF.Core.Infrastructure.Persistence.Validation;

var builder = WebApplication.CreateBuilder(args);

builder.Host.UseDefaultServiceProvider(options =>
{
    options.ValidateScopes = true;
    options.ValidateOnBuild = true;
});

builder.Services.AddControllers();

builder.Services.AddCoreApplication();

builder.Services.AddCoreInfrastructure(
    builder.Configuration);

builder.Services.AddBusinessApplication();

builder.Services.AddBusinessInfrastructure(
    builder.Configuration);

var app = builder.Build();

try
{
    var startupValidator = app.Services
        .GetRequiredService<StartupConfigurationValidator>();

    startupValidator.Validate(
        app.Environment.EnvironmentName);
}
catch
{
    app.Logger.LogCritical(
        "Inicialização bloqueada. " +
        "As configurações ou credenciais da aplicação são inválidas.");

    await app.DisposeAsync();

    Environment.ExitCode = 1;

    return;
}

app.MapControllers();

app.MapGet("/", () => Results.Ok(new
{
    Aplicacao = "DSF Business",
    Componente = "API",
    Status = "Online"
}));

var databaseStartupValidator =
    app.Services.GetRequiredService<DatabaseStartupValidator>();

await databaseStartupValidator.ValidateAsync(
    app.Lifetime.ApplicationStopping);

app.Run();

public partial class Program { }
