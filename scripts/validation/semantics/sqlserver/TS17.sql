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
) <> 24 OR EXISTS (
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
INSERT INTO cadastro.tipo_contato (
    codigo,
    nome,
    nativo,
    protegido,
    tipo_validacao,
    permite_verificacao,
    criado_em_utc
)
VALUES (
    'DSF_SEMANTIC_TEST',
    'Test',
    1,
    1,
    1,
    0,
    '2026-01-01T00:00:00+00:00'
);
INSERT INTO cadastro.pessoa_contato (
    pessoa_id,
    tipo_contato_id,
    valor,
    principal,
    ativo,
    criado_em_utc
)
SELECT
    p.id,
    t.id,
    'test',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
FROM cadastro.pessoa p
CROSS JOIN cadastro.tipo_contato t
WHERE p.codigo = 'DSF-SEMANTIC-TEST'
    AND t.codigo = 'DSF_SEMANTIC_TEST';

BEGIN TRY
    INSERT INTO cadastro.pessoa_contato(
        pessoa_id,
        tipo_contato_id,
        valor,
        principal,
        ativo,
        criado_em_utc
    )
    SELECT
        p.id,
        t.id,
        'test',
        1,
        1,
        '2026-01-01T00:00:00+00:00'
    FROM cadastro.pessoa p
    CROSS JOIN cadastro.tipo_contato t
    WHERE p.codigo = 'DSF-SEMANTIC-TEST'
        AND t.codigo = 'DSF_SEMANTIC_TEST';
    PRINT 'DSF_RESULT|TS17|accepted';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 2601
        OR (
            CHARINDEX(N'''ux_pessoa_contato_principal''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            AND CHARINDEX(N'"ux_pessoa_contato_principal"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
        )
        THROW;
    PRINT 'DSF_RESULT|TS17|ux_pessoa_contato_principal';
END CATCH;
IF @@TRANCOUNT > 0
    ROLLBACK;
PRINT 'DSF_ROLLBACK|TS17';
