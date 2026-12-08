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
) <> 22 OR EXISTS (
    SELECT 1
    FROM core.implantacao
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
    '__TOKEN__',
    'Test',
    '2026-01-01T00:00:00+00:00'
FROM core.implantacao
WHERE codigo = '__TOKEN__';
INSERT INTO cadastro.pessoa (
    organizacao_id,
    codigo,
    tipo_pessoa,
    nome_exibicao,
    criado_em_utc
)
SELECT
    id,
    '__TOKEN__',
    2,
    'Test',
    '2026-01-01T00:00:00+00:00'
FROM organizacional.organizacao
WHERE codigo = '__TOKEN__';
INSERT INTO cadastro.tipo_documento (
    codigo,
    nome,
    nativo,
    protegido,
    criado_em_utc,
    permite_pessoa_fisica,
    permite_pessoa_juridica,
    exige_pais_emissor,
    exige_estado_emissor,
    exige_orgao_emissor,
    exige_data_emissao,
    exige_data_validade,
    estrategia_validacao,
    estrategia_unicidade
)
VALUES (
    '__TOKEN__',
    'Test',
    1,
    1,
    '2026-01-01T00:00:00+00:00',
    1,
    1,
    0,
    0,
    0,
    0,
    0,
    'TEST',
    2
);
COMMIT;
