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
SELECT CASE WHEN (SELECT COUNT(*) FROM core.modulo_dependencia d
JOIN core.modulo a ON a.id = d.modulo_id
JOIN core.modulo b ON b.id = d.modulo_requerido_id WHERE a.codigo IN ('__TOKEN__-A', '__TOKEN__-B') AND b.codigo IN ('__TOKEN__-A', '__TOKEN__-B')) = 1
    AND EXISTS (SELECT 1 FROM core.modulo_dependencia d
JOIN core.modulo a ON a.id = d.modulo_id
JOIN core.modulo b ON b.id = d.modulo_requerido_id WHERE a.codigo = '__TOKEN__-A' AND b.codigo = '__TOKEN__-B')
    THEN '1' ELSE 'DSF_INVALID_COUNT' END;
