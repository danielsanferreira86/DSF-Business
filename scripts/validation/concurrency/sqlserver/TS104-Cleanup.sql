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

-- Check global occupancy, exact fixture ownership, and which contender committed.
BEGIN TRANSACTION;
DELETE FROM core.modulo_dependencia
WHERE modulo_id IN (SELECT id FROM core.modulo WHERE codigo IN ('__TOKEN__-A', '__TOKEN__-B'))
    AND modulo_requerido_id IN (SELECT id FROM core.modulo WHERE codigo IN ('__TOKEN__-A', '__TOKEN__-B'));
DELETE FROM core.modulo WHERE codigo IN ('__TOKEN__-A', '__TOKEN__-B');
DELETE FROM core.implantacao WHERE codigo = '__TOKEN__';
COMMIT;
SELECT CASE WHEN EXISTS (SELECT 1 FROM core.modulo WHERE codigo IN ('__TOKEN__-A', '__TOKEN__-B'))
    OR EXISTS (SELECT 1 FROM core.implantacao WHERE codigo = '__TOKEN__')
    THEN 'DSF_RESIDUAL' ELSE 'DSF_CLEAN' END;
