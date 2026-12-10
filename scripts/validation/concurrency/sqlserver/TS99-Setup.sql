SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT OFF;
IF DB_NAME() COLLATE Latin1_General_100_BIN2 <> 'dsf_business_test'
    OR ORIGINAL_LOGIN() <> 'dsf_test_migrator'
    OR SUSER_SNAME() <> 'dsf_test_migrator'
    OR USER_NAME() <> 'dsf_test_migrator'
    OR ISNULL(CONVERT(nvarchar(128), SERVERPROPERTY('InstanceName')), '') <> 'SQLEXPRESS'
    OR ISNULL(IS_SRVROLEMEMBER('sysadmin'), 1) <> 0
    OR ISNULL(IS_MEMBER('db_owner'), 1) <> 0
    THROW 51000, 'Wrong target', 1;

BEGIN TRANSACTION;
IF (
    SELECT COUNT(*)
    FROM core.historico_script
    WHERE categoria = 1 AND resultado = 2
) <> 25
    OR EXISTS (
        SELECT 1
        FROM core.implantacao
    )
    OR EXISTS (
        SELECT 1
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    )
    THROW 51001, 'Unexpected TEST baseline', 1;

INSERT INTO core.implantacao (
    uuid,
    codigo,
    descricao,
    situacao,
    criado_em_utc
)
VALUES (
    NEWID(),
    '__TOKEN__',
    'Fixture de concorrencia',
    1,
    '2026-01-01T00:00:00+00:00'
);
INSERT INTO organizacional.organizacao (
    implantacao_id,
    codigo,
    nome,
    criado_em_utc
)
SELECT
    id,
    '__TOKEN__',
    'Fixture de concorrencia',
    '2026-01-01T00:00:00+00:00'
FROM core.implantacao
WHERE codigo = '__TOKEN__';
IF NOT EXISTS (
    SELECT 1
    FROM core.implantacao
    WHERE codigo = '__TOKEN__'
)
    THROW 51002, 'Missing fixture', 1;
DECLARE @org_id bigint = (
    SELECT o.id
    FROM organizacional.organizacao o
    JOIN core.implantacao i
        ON i.id = o.implantacao_id
    WHERE i.codigo = '__TOKEN__'
        AND o.codigo = '__TOKEN__'
);
IF @org_id IS NULL
    THROW 51002, 'Missing fixture organization', 1;

INSERT INTO seguranca.usuario (
    organizacao_id,
    categoria_usuario,
    posicao_administrativa,
    login,
    nome_exibicao,
    senha_hash,
    situacao,
    exigir_troca_senha,
    criado_em_utc
)
VALUES (
    @org_id,
    3,
    1,
    CONCAT(LOWER('__TOKEN__'), '-base1'),
    'Fixture de concorrencia',
    'fixture-inutilizavel',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
);
INSERT INTO seguranca.usuario (
    organizacao_id,
    categoria_usuario,
    posicao_administrativa,
    login,
    nome_exibicao,
    senha_hash,
    situacao,
    exigir_troca_senha,
    criado_em_utc
)
VALUES (
    @org_id,
    3,
    2,
    CONCAT(LOWER('__TOKEN__'), '-base2'),
    'Fixture de concorrencia',
    'fixture-inutilizavel',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
);
INSERT INTO seguranca.usuario (
    organizacao_id,
    categoria_usuario,
    posicao_administrativa,
    login,
    nome_exibicao,
    senha_hash,
    situacao,
    exigir_troca_senha,
    criado_em_utc
)
VALUES (
    @org_id,
    3,
    3,
    CONCAT(LOWER('__TOKEN__'), '-base3'),
    'Fixture de concorrencia',
    'fixture-inutilizavel',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
);

INSERT INTO seguranca.usuario (
    organizacao_id,
    categoria_usuario,
    posicao_administrativa,
    login,
    nome_exibicao,
    senha_hash,
    situacao,
    exigir_troca_senha,
    criado_em_utc
)
VALUES (
    @org_id,
    3,
    NULL,
    CONCAT(LOWER('__TOKEN__'), '-a'),
    'Fixture de concorrencia',
    'fixture-inutilizavel',
    2,
    1,
    '2026-01-01T00:00:00+00:00'
),
    (
        @org_id,
        3,
        NULL,
        CONCAT(LOWER('__TOKEN__'), '-b'),
        'Fixture de concorrencia',
        'fixture-inutilizavel',
        2,
        1,
        '2026-01-01T00:00:00+00:00'
    );
COMMIT TRANSACTION;
