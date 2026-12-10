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
) <> 25 OR EXISTS (
    SELECT 1
    FROM core.implantacao
)
    THROW 51001, 'Unexpected TEST baseline', 1;

DECLARE @nodes TABLE (id bigint PRIMARY KEY);
DECLARE @root bigint;
BEGIN TRANSACTION;
BEGIN TRY
    WITH nodes AS (
        SELECT 1 AS n
        UNION ALL
        SELECT n + 1 FROM nodes WHERE n < 257
    )
    INSERT INTO core.modulo (codigo, nome, descricao, nativo, obrigatorio, permite_web, permite_mobile, ativo, criado_em_utc)
    OUTPUT inserted.id INTO @nodes
    SELECT CONVERT(nvarchar(36), NEWID()), 'Fixture', 'Fixture', 0, 0, 1, 0, 1, SYSUTCDATETIME()
    FROM nodes OPTION (MAXRECURSION 257);
    SELECT @root = MIN(id) FROM @nodes;
    INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
    SELECT id, @root, SYSUTCDATETIME() FROM @nodes WHERE id <> @root;
    SET STATISTICS IO ON;
    SET STATISTICS TIME ON;
    IF (SELECT COUNT(*) FROM core.modulo_dependencia WHERE modulo_requerido_id = @root) <> 256
        THROW 51003, 'Unexpected reverse dependency count', 1;
    SET STATISTICS TIME OFF;
    SET STATISTICS IO OFF;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
PRINT 'DSF_RESULT|TS107|accepted';
PRINT 'DSF_ROLLBACK|TS107';
