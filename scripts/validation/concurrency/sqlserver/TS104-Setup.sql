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
) <> 24
    OR EXISTS (
        SELECT 1
        FROM core.implantacao
    )
    OR EXISTS (
        SELECT 1
        FROM seguranca.usuario
        WHERE categoria_usuario = 1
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
INSERT INTO core.modulo (codigo, nome, descricao, nativo, obrigatorio, permite_web, permite_mobile, ativo, criado_em_utc)
SELECT c.codigo, c.codigo, 'Fixture DSF', 0, 0, 1, 0, 1, SYSUTCDATETIME()
FROM (VALUES ('__TOKEN__-A'), ('__TOKEN__-B')) AS c(codigo);
IF NOT EXISTS (SELECT 1 FROM core.capacidade WHERE codigo = 'MULTIORGANIZACAO')
    OR NOT EXISTS (SELECT 1 FROM core.parametro_definicao WHERE codigo = 'DSF_PRECISAO_QUANTIDADE')
    THROW 51002, 'Native catalogs required for contention test', 1;
COMMIT TRANSACTION;
