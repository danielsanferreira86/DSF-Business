using System.Data.Common;
using Dapper;
using DSF.Core.Domain.Enumerations;

namespace DSF.Core.Infrastructure.Auditoria;

internal static class AuditoriaTransacional
{
    internal static async Task<Guid> IniciarAsync(
        DbConnection connection, DbTransaction transaction, CancellationToken cancellationToken)
    {
        var correlacao = Guid.CreateVersion7();
        await connection.ExecuteAsync(new CommandDefinition(
            "INSERT INTO auditoria.contexto_transacao (correlacao_uuid) VALUES (@correlacao)",
            new { correlacao }, transaction, cancellationToken: cancellationToken));
        return correlacao;
    }

    internal static async Task RegistrarCriacaoImplantadorAsync(
        DbConnection connection, DbTransaction transaction, DatabaseProvider provider,
        Guid correlacao, long usuarioId, long perfilId, CancellationToken cancellationToken)
    {
        var identidadeSql = provider switch
        {
            DatabaseProvider.SqlServer => "SELECT ORIGINAL_LOGIN()",
            DatabaseProvider.PostgreSql => "SELECT session_user::text",
            _ => throw new NotSupportedException("Provedor nao suportado.")
        };
        var identidade = await connection.QuerySingleAsync<string>(new CommandDefinition(
            identidadeSql, transaction: transaction, cancellationToken: cancellationToken));
        var uuid = Guid.CreateVersion7();
        await connection.ExecuteAsync(new CommandDefinition(
            """
            INSERT INTO auditoria.evento
                (uuid, correlacao_uuid, modulo_id, tipo_evento_id, origem, canal_acesso,
                 entidade, registro_id, operacao, resultado, identidade_tecnica, ocorrido_em_utc)
            SELECT @uuid, @correlacao, m.id, t.id, @origem, @canal,
                   'seguranca.usuario', @usuarioId, 'INSERT', @resultado, @identidade, @utc
            FROM auditoria.tipo_evento t JOIN core.modulo m ON m.id = t.modulo_id
            WHERE t.codigo = 'DSF_CRIACAO_USUARIO' AND m.codigo = 'DSF_CORE'
              AND t.nivel_minimo = @nivel AND t.criticidade = 3
              AND t.ativo = @ativo AND t.obrigatorio = @ativo
            """, new { uuid, correlacao, usuarioId, identidade, utc = DateTimeOffset.UtcNow,
                origem = (short)OrigemAuditoria.Implantacao, canal = (short)CanalAcesso.Tecnico, resultado = (short)ResultadoAuditoria.Sucesso,
                nivel = (short)NivelAuditoria.Integral, ativo = true }, transaction,
            cancellationToken: cancellationToken));
        var eventoId = await connection.QuerySingleAsync<long>(new CommandDefinition(
            "SELECT id FROM auditoria.evento WHERE uuid = @uuid", new { uuid }, transaction,
            cancellationToken: cancellationToken));
        // Read only approved fields from the persisted user and profile link.
        var usuario = await connection.QuerySingleAsync<UsuarioAuditado>(new CommandDefinition(
            """
            SELECT u.categoria_usuario AS Categoria, u.posicao_administrativa AS Posicao,
                   u.login AS Login, u.nome_exibicao AS NomeExibicao,
                   u.situacao AS Situacao, u.exigir_troca_senha AS ExigirTrocaSenha,
                   u.versao AS Versao, up.perfil_id AS PerfilId
            FROM seguranca.usuario u
            JOIN seguranca.usuario_perfil up ON up.usuario_id = u.id
            WHERE u.id = @usuarioId AND up.perfil_id = @perfilId AND up.ativo = @ativo
            """, new { usuarioId, perfilId, ativo = true }, transaction,
            cancellationToken: cancellationToken));
        var detalhes = new (string Campo, TipoDadoAuditoria Tipo, string Valor)[]
        {
            ("categoria_usuario", TipoDadoAuditoria.Inteiro, Inteiro(usuario.Categoria)),
            ("posicao_administrativa", TipoDadoAuditoria.Inteiro, Inteiro(usuario.Posicao)),
            ("login", TipoDadoAuditoria.Texto, usuario.Login),
            ("nome_exibicao", TipoDadoAuditoria.Texto, usuario.NomeExibicao),
            ("situacao", TipoDadoAuditoria.Inteiro, Inteiro(usuario.Situacao)),
            ("exigir_troca_senha", TipoDadoAuditoria.Booleano, usuario.ExigirTrocaSenha ? "true" : "false"),
            ("perfil_id", TipoDadoAuditoria.Inteiro, Inteiro(usuario.PerfilId)),
            ("versao", TipoDadoAuditoria.Inteiro, Inteiro(usuario.Versao))
        };
        for (var i = 0; i < detalhes.Length; i++)
        {
            var detalhe = detalhes[i];
            await connection.ExecuteAsync(new CommandDefinition(
                """
                INSERT INTO auditoria.evento_detalhe
                    (evento_id, campo, tipo_dado, valor_novo, valor_protegido, ordem)
                VALUES (@eventoId, @Campo, @Tipo, @Valor, @protegido, @ordem)
                """, new { eventoId, detalhe.Campo, Tipo = (short)detalhe.Tipo, detalhe.Valor,
                    protegido = false, ordem = i + 1 }, transaction, cancellationToken: cancellationToken));
        }
    }
    private static string Inteiro(long valor) =>
        valor.ToString(System.Globalization.CultureInfo.InvariantCulture);

    private sealed class UsuarioAuditado
    {
        public long Categoria { get; set; }
        public long Posicao { get; set; }
        public string Login { get; set; } = string.Empty;
        public string NomeExibicao { get; set; } = string.Empty;
        public long Situacao { get; set; }
        public bool ExigirTrocaSenha { get; set; }
        public long Versao { get; set; }
        public long PerfilId { get; set; }
    }
}
