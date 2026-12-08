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
DELETE FROM seguranca.usuario
WHERE login IN (CONCAT(LOWER('__TOKEN__'), '-a'), CONCAT(LOWER('__TOKEN__'), '-b'))
    AND categoria_usuario = 1
    AND organizacao_id IS NULL;
DELETE FROM core.implantacao
WHERE codigo = '__TOKEN__';

SELECT CASE WHEN EXISTS (
    SELECT 1
    FROM seguranca.usuario
    WHERE login IN (CONCAT(LOWER('__TOKEN__'), '-a'), CONCAT(LOWER('__TOKEN__'),
                '-b'))
)
        OR EXISTS (
            SELECT 1
            FROM core.implantacao
            WHERE codigo = '__TOKEN__'
        )
    THEN 'DSF_RESIDUAL' ELSE 'DSF_CLEAN' END;
COMMIT TRANSACTION;
