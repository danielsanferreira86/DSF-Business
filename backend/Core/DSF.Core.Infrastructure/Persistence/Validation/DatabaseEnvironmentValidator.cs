using System.Data;
using System.Data.Common;
using DSF.Core.Infrastructure.Configuration.Options;

namespace DSF.Core.Infrastructure.Persistence.Validation;

internal sealed class DatabaseEnvironmentValidator
    : IDatabaseEnvironmentValidator
{
    private readonly IDatabaseEnvironmentIdentityReader
        _identityReader;

    public DatabaseEnvironmentValidator(
        IDatabaseEnvironmentIdentityReader identityReader)
    {
        ArgumentNullException.ThrowIfNull(identityReader);

        _identityReader = identityReader;
    }

    public async Task ValidateAsync(
        DbConnection connection,
        DatabaseOptions options,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(connection);
        ArgumentNullException.ThrowIfNull(options);

        cancellationToken.ThrowIfCancellationRequested();

        if (connection.State != ConnectionState.Open)
        {
            throw new DatabaseEnvironmentException(
                "DBENV001",
                "A conexão deve estar aberta para validar o ambiente.");
        }

        if (options.ExpectedEnvironmentId == Guid.Empty)
        {
            throw new DatabaseEnvironmentException(
                "DBENV003",
                "A identidade esperada do ambiente não foi configurada.");
        }

        IReadOnlyList<DatabaseEnvironmentIdentity> identities;

        try
        {
            identities = await _identityReader.ReadAsync(
                connection,
                options,
                cancellationToken);
        }
        catch (OperationCanceledException)
        {
            throw;
        }
        catch (DbException exception)
        {
            cancellationToken.ThrowIfCancellationRequested();

            throw new DatabaseEnvironmentException(
                "DBENV012",
                "Não foi possível consultar a identidade persistente do ambiente.",
                exception);
        }

        cancellationToken.ThrowIfCancellationRequested();

        if (identities.Count == 0)
        {
            throw new DatabaseEnvironmentException(
                "DBENV004",
                "A identidade persistente do ambiente não foi encontrada.");
        }

        if (identities.Count != 1)
        {
            throw new DatabaseEnvironmentException(
                "DBENV005",
                "Foram encontradas múltiplas identidades persistentes.");
        }

        var identity = identities[0];

        if (identity.Id != 1)
        {
            throw new DatabaseEnvironmentException(
                "DBENV006",
                "O identificador da identidade persistente é inválido.");
        }

        if (identity.Uuid == Guid.Empty)
        {
            throw new DatabaseEnvironmentException(
                "DBENV007",
                "A identidade persistente do ambiente está vazia.");
        }

        if (identity.Uuid != options.ExpectedEnvironmentId)
        {
            throw new DatabaseEnvironmentException(
                "DBENV008",
                "A identidade persistente não corresponde ao ambiente esperado.");
        }

        if (!string.Equals(
                identity.Banco,
                options.Name,
                StringComparison.Ordinal))
        {
            throw new DatabaseEnvironmentException(
                "DBENV009",
                "O banco conectado não corresponde ao banco esperado.");
        }

        if (!string.Equals(
                identity.IdentidadeAutenticada,
                options.Username,
                StringComparison.Ordinal))
        {
            throw new DatabaseEnvironmentException(
                "DBENV010",
                "A identidade autenticada não corresponde à identidade esperada.");
        }

        if (!string.Equals(
                identity.IdentidadeEfetiva,
                options.Username,
                StringComparison.Ordinal))
        {
            throw new DatabaseEnvironmentException(
                "DBENV011",
                "A identidade efetiva não corresponde à identidade esperada.");
        }
    }
}
