using Dapper;
using DSF.Core.Infrastructure.Auditoria;
using DSF.Core.Application.Persistence.Abstractions;
using DSF.Core.Application.Security.Abstractions;
using DSF.Core.Domain.Enumerations;
using DSF.Core.Infrastructure.Configuration.Options;
using Microsoft.Extensions.Options;

namespace DSF.Core.Infrastructure.Security.Repositories;

public sealed class ImplantadorRepository
    : IImplantadorRepository
{
    private readonly IDatabaseConnectionFactory _connectionFactory;
    private readonly DatabaseProvider _provider;

    public ImplantadorRepository(
        IDatabaseConnectionFactory connectionFactory,
        IOptions<DatabaseOptions> options)
    {
        _connectionFactory = connectionFactory;
        _provider = options.Value.Provider;
    }

    public async Task<long> CriarAsync(
        string login,
        string nomeExibicao,
        string senhaHash,
        CancellationToken cancellationToken = default)
    {
        ValidarDados(login, nomeExibicao, senhaHash);

        await using var connection =
            await _connectionFactory.OpenConnectionAsync(
                cancellationToken);

        await using var transaction =
            await connection.BeginTransactionAsync(
                cancellationToken);

        try
        {
            var implantadorExistente =
                await connection.ExecuteScalarAsync<long>(
                    new CommandDefinition(
                        """
                        SELECT COUNT(*)
                        FROM seguranca.usuario
                        WHERE categoria_usuario = 1
                          AND posicao_administrativa = 1
                        """,
                        transaction: transaction,
                        cancellationToken: cancellationToken));

            if (implantadorExistente > 0)
            {
                throw new InvalidOperationException(
                    "Ja existe um Implantador cadastrado.");
            }

            var perfilId =
                await connection.QuerySingleOrDefaultAsync<long?>(
                    new CommandDefinition(
                        """
                        SELECT id
                        FROM seguranca.perfil
                        WHERE codigo = @Codigo
                          AND organizacao_id IS NULL
                          AND nativo = @Verdadeiro
                          AND protegido = @Verdadeiro
                          AND ativo = @Verdadeiro
                        """,
                        new
                        {
                            Codigo = "DSF_IMPLANTADOR",
                            Verdadeiro = true
                        },
                        transaction,
                        cancellationToken: cancellationToken));

            if (perfilId is null)
            {
                throw new InvalidOperationException(
                    "Perfil nativo do Implantador indisponivel.");
            }

            var correlacao = await AuditoriaTransacional.IniciarAsync(
                connection, transaction, cancellationToken);

            var criadoEmUtc = DateTimeOffset.UtcNow;

            var usuarioId =
                await connection.QuerySingleAsync<long>(
                    new CommandDefinition(
                        ObterSqlInclusaoUsuario(),
                        new
                        {
                            Login = login,
                            NomeExibicao = nomeExibicao,
                            SenhaHash = senhaHash,
                            CriadoEmUtc = criadoEmUtc,
                            ExigirTrocaSenha = true
                        },
                        transaction,
                        cancellationToken: cancellationToken));

            var vinculosCriados =
                await connection.ExecuteAsync(
                    new CommandDefinition(
                        """
                        INSERT INTO seguranca.usuario_perfil
                        (
                            usuario_id,
                            perfil_id,
                            ativo,
                            criado_em_utc,
                            versao
                        )
                        VALUES
                        (
                            @UsuarioId,
                            @PerfilId,
                            @Ativo,
                            @CriadoEmUtc,
                            1
                        )
                        """,
                        new
                        {
                            UsuarioId = usuarioId,
                            PerfilId = perfilId.Value,
                            Ativo = true,
                            CriadoEmUtc = criadoEmUtc
                        },
                        transaction,
                        cancellationToken: cancellationToken));

            if (vinculosCriados != 1)
            {
                throw new InvalidOperationException(
                    "Falha na vinculacao do perfil.");
            }

            await AuditoriaTransacional.RegistrarCriacaoImplantadorAsync(
                connection, transaction, _provider, correlacao, usuarioId,
                perfilId.Value, cancellationToken);

            await transaction.CommitAsync(cancellationToken);

            return usuarioId;
        } catch
        {
            await transaction.RollbackAsync(
                CancellationToken.None);

            throw;
        }
    }

    private string ObterSqlInclusaoUsuario()
    {
        return _provider switch
        {
            DatabaseProvider.SqlServer =>
                """
                INSERT INTO seguranca.usuario
                (
                    categoria_usuario,
                    posicao_administrativa,
                    login,
                    nome_exibicao,
                    senha_hash,
                    situacao,
                    exigir_troca_senha,
                    criado_em_utc,
                    versao
                )
                OUTPUT INSERTED.id
                VALUES
                (
                    1,
                    1,
                    @Login,
                    @NomeExibicao,
                    @SenhaHash,
                    4,
                    @ExigirTrocaSenha,
                    @CriadoEmUtc,
                    1
                )
                """,

            DatabaseProvider.PostgreSql =>
                """
                INSERT INTO seguranca.usuario
                (
                    categoria_usuario,
                    posicao_administrativa,
                    login,
                    nome_exibicao,
                    senha_hash,
                    situacao,
                    exigir_troca_senha,
                    criado_em_utc,
                    versao
                )
                VALUES
                (
                    1,
                    1,
                    @Login,
                    @NomeExibicao,
                    @SenhaHash,
                    4,
                    @ExigirTrocaSenha,
                    @CriadoEmUtc,
                    1
                )
                RETURNING id
                """,

            _ => throw new NotSupportedException(
                "Provedor de banco de dados nao suportado.")
        };
    }

    private static void ValidarDados(
        string login,
        string nomeExibicao,
        string senhaHash)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(login);
        ArgumentException.ThrowIfNullOrWhiteSpace(nomeExibicao);
        ArgumentException.ThrowIfNullOrWhiteSpace(senhaHash);

        if (login.Length > 100 ||
            login.Any(c =>
                !(c is >= 'a' and <= 'z' ||
                  c is >= '0' and <= '9' ||
                  c is '.' or '_' or '-')))
        {
            throw new ArgumentException(
                "Login invalido.",
                nameof(login));
        }

        if (nomeExibicao.Length > 150)
        {
            throw new ArgumentException(
                "Nome de exibicao excede o limite permitido.",
                nameof(nomeExibicao));
        }

        if (senhaHash.Length > 500 ||
            !senhaHash.StartsWith(
                "$argon2id$",
                StringComparison.Ordinal))
        {
            throw new ArgumentException(
                "Formato de hash invalido.",
                nameof(senhaHash));
        }
    }
}
