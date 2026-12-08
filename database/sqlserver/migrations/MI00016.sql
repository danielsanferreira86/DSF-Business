-- DSF Business Starter Kit
-- MI00016 - Restricoes de seguranca
-- Provider: SQL Server
-- Transaction controlled by DSF Database Migrator.

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

-- =====================================================
-- 01. Situacao do usuario
-- =====================================================

ALTER TABLE seguranca.usuario
WITH CHECK ADD CONSTRAINT ck_usuario_situacao
-- 1 ativo, 2 inativo, 3 bloqueado, 4 aguardando ativacao.
CHECK (situacao IN (1, 2, 3, 4));

-- =====================================================
-- 02. Posicao administrativa
-- =====================================================

-- A validacao usa as mesmas categorias e situacoes do preenchimento.
IF EXISTS (
    SELECT categoria_usuario
    FROM seguranca.usuario
    WHERE categoria_usuario IN (1, 2, 3)
      AND situacao IN (1, 3, 4)
    GROUP BY categoria_usuario
    HAVING COUNT_BIG(*) > CASE WHEN categoria_usuario = 3 THEN 4 ELSE 1 END
)
    THROW 51024, 'MI00016: limite de posicoes administrativas excedido.', 1;

ALTER TABLE seguranca.usuario
ADD posicao_administrativa SMALLINT NULL;

-- Contas privilegiadas ativas, bloqueadas e pendentes reservam posicao.
-- Inativos e convencionais ficam sem posicao.

EXEC sys.sp_executesql N'
    ;WITH posicoes AS (
        SELECT
            id,
            ROW_NUMBER() OVER (
                PARTITION BY categoria_usuario
                ORDER BY id
            ) AS posicao
        FROM seguranca.usuario
        WHERE categoria_usuario IN (1, 2, 3)
          AND situacao IN (1, 3, 4)
    )
    UPDATE u
       SET posicao_administrativa =
           CONVERT(SMALLINT, p.posicao)
    FROM seguranca.usuario u
    INNER JOIN posicoes p ON p.id = u.id;
';

-- =====================================================
-- 03. Validacao das posicoes administrativas
-- =====================================================

EXEC sys.sp_executesql N'
    ALTER TABLE seguranca.usuario
    WITH CHECK ADD CONSTRAINT ck_usuario_posicao_admin
    CHECK (
        (
            situacao = 2
            AND posicao_administrativa IS NULL
        )
        OR
        (
            categoria_usuario = 4
            AND posicao_administrativa IS NULL
        )
        OR
        (
            situacao IN (1, 3, 4)
            AND categoria_usuario IN (1, 2)
            AND posicao_administrativa IS NOT NULL
            AND posicao_administrativa = 1
        )
        OR
        (
            situacao IN (1, 3, 4)
            AND categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
            AND posicao_administrativa BETWEEN 1 AND 4
        )
    );
';

-- =====================================================
-- 04. Exclusividade das posicoes administrativas
-- =====================================================

EXEC sys.sp_executesql N'
    CREATE UNIQUE INDEX ux_usuario_posicao_admin
    ON seguranca.usuario (
        categoria_usuario,
        posicao_administrativa
    )
    WHERE posicao_administrativa IS NOT NULL;
';

-- =====================================================
-- 05. Identidade de autenticacao
-- =====================================================

ALTER TABLE seguranca.usuario
WITH CHECK ADD CONSTRAINT ck_usuario_login
CHECK (
    DATALENGTH(login) > 0
    AND DATALENGTH(login) =
        DATALENGTH(LTRIM(RTRIM(login)))
    AND login COLLATE Latin1_General_100_BIN2
        NOT LIKE N'%[^a-z0-9._-]%'
);

CREATE UNIQUE INDEX ux_usuario_login
ON seguranca.usuario (login);

-- =====================================================
-- 06. Vinculo organizacional da pessoa
-- =====================================================

ALTER TABLE seguranca.usuario
WITH CHECK ADD CONSTRAINT ck_usuario_pessoa_org
CHECK (
    pessoa_id IS NULL
    OR organizacao_id IS NOT NULL
);

-- =====================================================
-- 07. Protecao dos codigos nativos
-- =====================================================

ALTER TABLE seguranca.perfil
WITH CHECK ADD CONSTRAINT ck_perfil_codigo_nativo
CHECK (
    (
        nativo = 1
        AND protegido = 1
        AND LEFT(codigo, 4)
            COLLATE Latin1_General_100_BIN2 = N'DSF_'
    )
    OR
    (
        nativo = 0
        AND LEFT(UPPER(codigo), 4)
            COLLATE Latin1_General_100_BIN2 <> N'DSF_'
    )
);

-- =====================================================
-- 08. Exclusividade de atribuicoes ativas
-- =====================================================

CREATE UNIQUE INDEX ux_usuario_perfil_global
ON seguranca.usuario_perfil (
    usuario_id,
    perfil_id
)
WHERE ativo = 1
  AND empresa_id IS NULL
  AND estabelecimento_id IS NULL;

CREATE UNIQUE INDEX ux_usuario_perfil_empresa
ON seguranca.usuario_perfil (
    usuario_id,
    perfil_id,
    empresa_id
)
WHERE ativo = 1
  AND empresa_id IS NOT NULL
  AND estabelecimento_id IS NULL;

CREATE UNIQUE INDEX ux_usuario_perfil_estab
ON seguranca.usuario_perfil (
    usuario_id,
    perfil_id,
    estabelecimento_id
)
WHERE ativo = 1
  AND estabelecimento_id IS NOT NULL;

-- =====================================================
-- 09. Correspondencia usuario e dispositivo
-- =====================================================

ALTER TABLE seguranca.usuario_dispositivo
ADD CONSTRAINT uq_dispositivo_usuario_id
UNIQUE (usuario_id, id);

ALTER TABLE seguranca.usuario_sessao
WITH CHECK ADD CONSTRAINT fk_sessao_usuario_dispositivo
FOREIGN KEY (usuario_id, dispositivo_id)
REFERENCES seguranca.usuario_dispositivo (usuario_id, id);

-- =====================================================
-- 10. Integridade temporal dos dispositivos
-- =====================================================

ALTER TABLE seguranca.usuario_dispositivo
WITH CHECK ADD CONSTRAINT ck_dispositivo_periodo
CHECK (
    ultimo_acesso_em_utc >= primeiro_acesso_em_utc
    AND (
        revogado_em_utc IS NULL
        OR revogado_em_utc >= primeiro_acesso_em_utc
    )
);

-- =====================================================
-- 11. Integridade temporal das sessoes
-- =====================================================

ALTER TABLE seguranca.usuario_sessao
WITH CHECK ADD CONSTRAINT ck_sessao_periodo
CHECK (
    expira_em_utc > iniciada_em_utc
    AND ultima_atividade_em_utc >= iniciada_em_utc
    AND ultima_atividade_em_utc <= expira_em_utc
    AND (
        encerrada_em_utc IS NULL
        OR encerrada_em_utc >= ultima_atividade_em_utc
    )
);

-- =====================================================
-- 12. Integridade temporal do MFA
-- =====================================================

ALTER TABLE seguranca.usuario_mfa
WITH CHECK ADD CONSTRAINT ck_mfa_periodo
CHECK (
    (
        confirmado_em_utc IS NULL
        OR confirmado_em_utc >= criado_em_utc
    )
    AND
    (
        revogado_em_utc IS NULL
        OR revogado_em_utc >= criado_em_utc
    )
    AND
    (
        confirmado_em_utc IS NULL
        OR revogado_em_utc IS NULL
        OR revogado_em_utc >= confirmado_em_utc
    )
);

-- =====================================================
-- 13. Integridade temporal dos tokens
-- =====================================================

ALTER TABLE seguranca.usuario_token
ADD CONSTRAINT ck_token_periodo
CHECK (
    expira_em_utc > criado_em_utc
    AND (
        utilizado_em_utc IS NULL
        OR (
            utilizado_em_utc >= criado_em_utc
            AND utilizado_em_utc <= expira_em_utc
        )
    )
    AND (
        revogado_em_utc IS NULL
        OR revogado_em_utc >= criado_em_utc
    )
);

-- =====================================================
-- 14. Prevencao de autorreferencia do token
-- =====================================================

ALTER TABLE seguranca.usuario_token
ADD CONSTRAINT ck_token_autorreferencia
CHECK (
    token_anterior_id IS NULL
    OR token_anterior_id <> id
);

-- =====================================================
-- 15. Correspondencia entre token e sessao
-- =====================================================

ALTER TABLE seguranca.usuario_sessao
ADD CONSTRAINT uq_sessao_usuario_id
UNIQUE (usuario_id, id);

ALTER TABLE seguranca.usuario_token
ADD CONSTRAINT fk_token_usuario_sessao
FOREIGN KEY (usuario_id, sessao_id)
REFERENCES seguranca.usuario_sessao (usuario_id, id);

-- =====================================================
-- 16. Correspondencia na renovacao de tokens
-- =====================================================

ALTER TABLE seguranca.usuario_token
ADD CONSTRAINT uq_token_usuario_id
UNIQUE (usuario_id, id);

ALTER TABLE seguranca.usuario_token
ADD CONSTRAINT fk_token_anterior_usuario
FOREIGN KEY (usuario_id, token_anterior_id)
REFERENCES seguranca.usuario_token (usuario_id, id);

-- =====================================================
-- 17. Integridade do historico de acesso
-- =====================================================

ALTER TABLE seguranca.usuario_historico_acesso
ADD CONSTRAINT ck_historico_acesso_usuario
CHECK (
    usuario_id IS NOT NULL
    OR (
        sessao_id IS NULL
        AND dispositivo_id IS NULL
    )
);

ALTER TABLE seguranca.usuario_historico_acesso
ADD CONSTRAINT fk_hist_acesso_usuario_sessao
FOREIGN KEY (usuario_id, sessao_id)
REFERENCES seguranca.usuario_sessao (usuario_id, id);

ALTER TABLE seguranca.usuario_historico_acesso
ADD CONSTRAINT fk_hist_acesso_usuario_disp
FOREIGN KEY (usuario_id, dispositivo_id)
REFERENCES seguranca.usuario_dispositivo (usuario_id, id);

-- =====================================================
-- 18. Correspondencia entre empresa e estabelecimento
-- =====================================================

ALTER TABLE organizacional.estabelecimento
ADD CONSTRAINT uq_estab_empresa_id
UNIQUE (empresa_id, id);

ALTER TABLE seguranca.usuario_perfil
ADD CONSTRAINT ck_usuario_perfil_escopo
CHECK (
    estabelecimento_id IS NULL
    OR empresa_id IS NOT NULL
);

ALTER TABLE seguranca.usuario_perfil
ADD CONSTRAINT fk_usuario_perfil_empresa_estab
FOREIGN KEY (empresa_id, estabelecimento_id)
REFERENCES organizacional.estabelecimento (empresa_id, id);

-- =====================================================
-- 19. Correspondencia do escopo da sessao
-- =====================================================

ALTER TABLE seguranca.usuario_sessao
ADD CONSTRAINT ck_sessao_escopo
CHECK (
    estabelecimento_id IS NULL
    OR empresa_id IS NOT NULL
);

ALTER TABLE seguranca.usuario_sessao
ADD CONSTRAINT fk_sessao_empresa_estab
FOREIGN KEY (empresa_id, estabelecimento_id)
REFERENCES organizacional.estabelecimento (
    empresa_id,
    id
);

-- =====================================================
-- 20. Unicidade do hash de autenticacao
-- =====================================================

-- DSF-OC-00023: o formato textual legado nao possui conversao comprovada.
-- O lock permanece ate o fim da transacao do migrator.
IF EXISTS (SELECT 1 FROM seguranca.usuario_token WITH (TABLOCKX, HOLDLOCK))
    THROW 51023, 'MI00016: formato legado de token_hash sem conversao comprovada.', 1;

ALTER TABLE seguranca.usuario_token DROP COLUMN token_hash;

EXEC sys.sp_executesql N'
    ALTER TABLE seguranca.usuario_token
    ADD token_hash VARBINARY(32) NOT NULL
        CONSTRAINT ck_token_hash_tamanho CHECK (DATALENGTH(token_hash) = 32);
';

EXEC sys.sp_executesql N'
    CREATE UNIQUE INDEX ux_usuario_token_hash
    ON seguranca.usuario_token (token_hash);
';

-- End MI00016.
