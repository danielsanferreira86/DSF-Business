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
IF (
    SELECT COUNT(*)
    FROM core.historico_script
    WHERE categoria = 1 AND resultado = 2
) <> 22 OR EXISTS (
    SELECT 1
    FROM core.implantacao
)
    THROW 51001, 'Unexpected TEST baseline', 1;
BEGIN TRANSACTION;
INSERT INTO core.implantacao (
    uuid,
    codigo,
    descricao,
    situacao,
    criado_em_utc
)
VALUES (
    NEWID(),
    'DSF-SEMANTIC-TEST',
    'DSF semantic test',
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
    'DSF-SEMANTIC-TEST',
    'Test',
    '2026-01-01T00:00:00+00:00'
FROM core.implantacao
WHERE codigo = 'DSF-SEMANTIC-TEST';
INSERT INTO cadastro.pessoa (
    organizacao_id,
    codigo,
    tipo_pessoa,
    nome_exibicao,
    criado_em_utc
)
SELECT
    id,
    'DSF-SEMANTIC-TEST',
    2,
    'Test',
    '2026-01-01T00:00:00+00:00'
FROM organizacional.organizacao
WHERE codigo = 'DSF-SEMANTIC-TEST';
INSERT INTO cadastro.pessoa_juridica (pessoa_id, organizacao_id, razao_social)
SELECT
    id,
    organizacao_id,
    'Test'
FROM cadastro.pessoa
WHERE codigo = 'DSF-SEMANTIC-TEST';
INSERT INTO organizacional.empresa (
    organizacao_id,
    pessoa_id,
    codigo,
    nome_exibicao,
    criado_em_utc
)
SELECT
    organizacao_id,
    id,
    'DSF-SEMANTIC-TEST',
    'Test',
    '2026-01-01T00:00:00+00:00'
FROM cadastro.pessoa
WHERE codigo = 'DSF-SEMANTIC-TEST';
INSERT INTO core.modulo (
    codigo,
    nome,
    descricao,
    nativo,
    obrigatorio,
    permite_web,
    permite_mobile,
    ativo,
    criado_em_utc
)
VALUES (
    'DSF-SEMANTIC-TEST',
    'Test',
    'Test',
    1,
    0,
    1,
    0,
    1,
    '2026-01-01T00:00:00+00:00'
);
INSERT INTO cadastro.papel_pessoa (
    codigo,
    nome,
    nativo,
    protegido,
    criado_em_utc,
    modulo_id,
    permite_pessoa_fisica,
    permite_pessoa_juridica
)
SELECT
    'DSF-SEMANTIC-TEST',
    'Test',
    1,
    1,
    '2026-01-01T00:00:00+00:00',
    id,
    1,
    1
FROM core.modulo
WHERE codigo = 'DSF-SEMANTIC-TEST';
INSERT INTO cadastro.pessoa_papel (
    organizacao_id,
    pessoa_id,
    papel_pessoa_id,
    empresa_id,
    data_inicio,
    criado_em_utc
)
SELECT
    e.organizacao_id,
    e.pessoa_id,
    r.id,
    e.id,
    '2026-01-01',
    '2026-01-01T00:00:00+00:00'
FROM organizacional.empresa e
CROSS JOIN cadastro.papel_pessoa r
WHERE e.codigo = 'DSF-SEMANTIC-TEST'
    AND r.codigo = 'DSF-SEMANTIC-TEST';
BEGIN TRY
    INSERT INTO cadastro.pessoa_papel(
        organizacao_id,
        pessoa_id,
        papel_pessoa_id,
        empresa_id,
        data_inicio,
        criado_em_utc
    )
    SELECT
        e.organizacao_id,
        e.pessoa_id,
        r.id,
        e.id,
        '2026-01-01',
        '2026-01-01T00:00:00+00:00'
    FROM organizacional.empresa e
    CROSS JOIN cadastro.papel_pessoa r
    WHERE e.codigo = 'DSF-SEMANTIC-TEST'
        AND r.codigo = 'DSF-SEMANTIC-TEST';
    PRINT 'DSF_RESULT|TS11|accepted';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 2601
        OR (
            CHARINDEX(N'''ux_pessoa_papel_ativo''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            AND CHARINDEX(N'"ux_pessoa_papel_ativo"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
        )
        THROW;
    PRINT 'DSF_RESULT|TS11|ux_pessoa_papel_ativo';
END CATCH;
IF @@TRANCOUNT > 0
    ROLLBACK;
PRINT 'DSF_ROLLBACK|TS11';
