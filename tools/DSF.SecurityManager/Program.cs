using DSF.Core.Application.DependencyInjection;
using DSF.Core.Application.Persistence.Abstractions;
using DSF.Core.Infrastructure.Configuration.Options;
using DSF.Core.Infrastructure.Configuration.Validation;
using DSF.Core.Infrastructure.DependencyInjection;
using DSF.SecurityManager.Commands;
using DSF.Core.Infrastructure.Security.Exceptions;
using DSF.Core.Infrastructure.Persistence.Validation;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;

if (args.Length != 2 ||
    args[0] != "criar-implantador")
{
    Console.Error.WriteLine(
        "Uso: DSF.SecurityManager criar-implantador " +
        "<IdentityMismatch|Cancel|Create>");

    return 1;
}

var scenario = args[1];

if (scenario is not ("IdentityMismatch" or "Cancel" or "Create"))
{
    Console.Error.WriteLine(
        "[BLOQUEADO] Cenario de execucao invalido.");

    return 1;
}

using var cancellation = new CancellationTokenSource();

Console.CancelKeyPress += (_, eventArgs) =>
{
    eventArgs.Cancel = true;
    cancellation.Cancel();
};

try
{
    var configuration = new ConfigurationBuilder()
        .AddEnvironmentVariables()
        .Build();

    var services = new ServiceCollection();

    // Configuracao compartilhada.
    services.AddSingleton<IConfiguration>(configuration);

    services.AddCoreApplication();
    services.AddCoreInfrastructure(configuration);

    services.AddTransient<CriarImplantadorCommand>();

    await using var provider =
        services.BuildServiceProvider(
            new ServiceProviderOptions
            {
                ValidateScopes = true,
                ValidateOnBuild = true
            });

    var ambiente = provider
        .GetRequiredService<IOptions<EnvironmentOptions>>()
        .Value;

    if (!string.Equals(
            ambiente.Name,
            EnvironmentOptions.Test,
            StringComparison.Ordinal))
    {
        Console.Error.WriteLine(
            "[BLOQUEADO] Operacao permitida somente em TEST.");

        return 1;
    }

    provider
        .GetRequiredService<StartupConfigurationValidator>()
        .Validate(EnvironmentOptions.Test);

    var database = provider
        .GetRequiredService<IOptions<DatabaseOptions>>()
        .Value;

    Console.WriteLine("DSF-Business | Security Manager");
    Console.WriteLine("--------------------------------");
    Console.WriteLine($"Ambiente: {ambiente.Name}");
    Console.WriteLine($"Provedor: {database.Provider}");
    Console.WriteLine($"Banco: {database.Name}");

    var connectionFactory = provider
        .GetRequiredService<IDatabaseConnectionFactory>();

    await using (var connection =
        await connectionFactory.OpenConnectionAsync(
            cancellation.Token))
    {
        Console.WriteLine(
            "[OK] Identidade persistente validada.");
    }

    if (scenario == "IdentityMismatch")
    {
        Console.Error.WriteLine(
            "[BLOQUEADO] Identidade divergente esperada, " +
            "mas a validacao foi aceita.");

        return 1;
    }

    if (scenario == "Cancel")
    {
        Console.WriteLine(
            "[OK] Operacao cancelada pelo cenario de homologacao.");

        return 2;
    }

    if (scenario != "Create")
    {
        Console.Error.WriteLine(
            "[BLOQUEADO] Persistencia nao autorizada.");

        return 1;
    }

    var criarImplantadorCommand = provider
        .GetRequiredService<CriarImplantadorCommand>();

    return await criarImplantadorCommand.ExecuteAsync(
        cancellation.Token);
}
catch (OperationCanceledException)
{
    Console.WriteLine("Operacao cancelada.");
    return 2;
}
catch (AggregateException exception)
{
    Console.Error.WriteLine(
        "[ERRO] Falha na inicializacao dos servicos.");

    foreach (var inner in exception.Flatten().InnerExceptions)
    {
        Console.Error.WriteLine(
            $"Tipo: {inner.GetType().FullName}");

        Console.Error.WriteLine(
            $"Mensagem: {inner.Message}");
    }

    return 1;
}
catch (OptionsValidationException)
{
    Console.Error.WriteLine(
        "[BLOQUEADO] Configuracao obrigatoria ausente ou invalida.");

    return 1;
}
catch (DatabaseCredentialException)
{
    Console.Error.WriteLine(
        "[BLOQUEADO] Credencial de banco nao disponibilizada.");

    return 1;
}
catch (Microsoft.Data.SqlClient.SqlException exception)
{
    Console.Error.WriteLine(
        "[ERRO] Falha de acesso ao SQL Server.");

    Console.Error.WriteLine(
        $"Codigo SQL Server: {exception.Number}");

    Console.Error.WriteLine(
        $"Estado: {exception.State}");

    return 1;
}
catch (Npgsql.PostgresException exception)
{
    Console.Error.WriteLine(
        "[ERRO] Falha reportada pelo PostgreSQL.");

    Console.Error.WriteLine(
        $"SQLSTATE: {exception.SqlState}");

    return 1;
}
catch (Npgsql.NpgsqlException exception)
{
    Console.Error.WriteLine(
        "[ERRO] Falha de acesso ao PostgreSQL.");

    Console.Error.WriteLine(
        $"Tipo interno: " +
        $"{exception.InnerException?.GetType().Name ?? "Indisponivel"}");

    return 1;
}
catch (DatabaseEnvironmentException exception)
{
    Console.Error.WriteLine(
        $"[BLOQUEADO] Validacao do ambiente: {exception.Code}");

    switch (exception.InnerException)
    {
        case Microsoft.Data.SqlClient.SqlException sqlException:
            Console.Error.WriteLine(
                $"Codigo SQL Server: {sqlException.Number}");

            Console.Error.WriteLine(
                $"Estado: {sqlException.State}");
            break;

        case Npgsql.PostgresException pgException:
            Console.Error.WriteLine(
                $"SQLSTATE: {pgException.SqlState}");
            break;

        case Exception innerException:
            Console.Error.WriteLine(
                $"Tipo interno: {innerException.GetType().Name}");
            break;
    }

    return 1;
}
catch (Exception exception)
{
    Console.Error.WriteLine(
        $"[ERRO] Operacao nao concluida: " +
        exception.GetType().Name);

    return 1;
}
