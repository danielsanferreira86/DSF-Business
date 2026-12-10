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

INSERT INTO cadastro.pais (
    nome,
    iso2,
    iso3,
    origem_dados,
    situacao_validacao,
    criado_em_utc
)
VALUES (
    'Brazil',
    'BR',
    'BRA',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
), (
    'Other',
    'ZZ',
    'ZZZ',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
);
INSERT INTO cadastro.estado (
    pais_id,
    nome,
    origem_dados,
    situacao_validacao,
    criado_em_utc
)
SELECT
    id,
    'Test',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
FROM cadastro.pais
WHERE iso2 = 'BR';
INSERT INTO cadastro.estado (
    pais_id,
    nome,
    origem_dados,
    situacao_validacao,
    criado_em_utc
)
SELECT
    id,
    'Second',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
FROM cadastro.pais
WHERE iso2 = 'BR';
INSERT INTO cadastro.estado (
    pais_id,
    nome,
    origem_dados,
    situacao_validacao,
    criado_em_utc
)
SELECT
    id,
    'Foreign',
    1,
    1,
    '2026-01-01T00:00:00+00:00'
FROM cadastro.pais
WHERE iso2 = 'ZZ';
INSERT INTO cadastro.cidade (
    pais_id,
    pais_iso2,
    estado_id,
    nome,
    origem_dados,
    situacao_validacao,
    criado_em_utc,
    estado_chave
)
SELECT
    id,
    iso2,
    (
        SELECT id
        FROM cadastro.estado
        WHERE pais_id = p.id
            AND nome = 'Test'
    ),
    'Test',
    1,
    1,
    '2026-01-01T00:00:00+00:00',
    COALESCE ((
        SELECT id
        FROM cadastro.estado
        WHERE pais_id = p.id
            AND nome = 'Test'
    ), CAST(0 AS BIGINT))
FROM cadastro.pais p
WHERE iso2 = 'BR';
INSERT INTO cadastro.cidade (
    pais_id,
    pais_iso2,
    estado_id,
    nome,
    origem_dados,
    situacao_validacao,
    criado_em_utc,
    estado_chave
)
SELECT
    id,
    iso2,
    (
        SELECT id
        FROM cadastro.estado
        WHERE pais_id = p.id
            AND nome = 'Test'
    ),
    'SecondCity',
    1,
    1,
    '2026-01-01T00:00:00+00:00',
    COALESCE ((
        SELECT id
        FROM cadastro.estado
        WHERE pais_id = p.id
            AND nome = 'Test'
    ), CAST(0 AS BIGINT))
FROM cadastro.pais p
WHERE iso2 = 'BR';
BEGIN TRY
    UPDATE cadastro.cidade
    SET estado_id = NULL,
        estado_chave = 0
    WHERE nome = 'Test';
    PRINT 'DSF_RESULT|TS46|accepted';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 547
        OR (
            CHARINDEX(N'''ck_cidade_br_estado''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            AND CHARINDEX(N'"ck_cidade_br_estado"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
        )
        THROW;
    PRINT 'DSF_RESULT|TS46|ck_cidade_br_estado';
END CATCH;
IF @@TRANCOUNT > 0
    ROLLBACK;
PRINT 'DSF_ROLLBACK|TS46';
