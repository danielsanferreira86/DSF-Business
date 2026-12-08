using System.Runtime.CompilerServices;
using Microsoft.Extensions.Options;

[assembly: InternalsVisibleTo("DSF.API.Tests")]

internal static class StartupRejection
{
    internal static readonly EventId Blocked = new(1001, "StartupRejected");

    internal static async ValueTask<Exception?> ValidateAsync(
        Action validate, ILogger logger, Func<ValueTask> dispose, TextWriter diagnostics)
    {
        try
        {
            validate();
            return null;
        }
        catch (Exception cause)
        {
            Environment.ExitCode = 1;
            // Apenas identificadores de tipo chegam aos destinos de diagnóstico.
            var reason = cause is OptionsValidationException options
                ? options.OptionsType.Name
                : cause.GetType().Name;

            try
            {
                logger.LogCritical(Blocked, "Inicialização bloqueada. Causa: {Reason}.", reason);
            }
            catch (Exception)
            {
                TryReport(diagnostics, $"Inicialização bloqueada. Causa: {reason}. Falha no logging.");
            }

            try
            {
                await dispose();
            }
            catch (Exception)
            {
                TryReport(diagnostics, $"Inicialização bloqueada. Causa: {reason}. Falha no descarte.");
            }

            return cause;
        }
    }

    private static void TryReport(TextWriter diagnostics, string message)
    {
        try
        {
            diagnostics.WriteLine(message);
        }
        catch (Exception)
        {
            // Um destino indisponível não pode substituir a rejeição primária.
        }
    }
}
