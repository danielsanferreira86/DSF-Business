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
IF NOT EXISTS (
    SELECT 1
    FROM core.implantacao
    WHERE codigo = '__TOKEN__'
)
    THROW 51002, 'Missing fixture', 1;

INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
VALUES (
    (SELECT id FROM core.modulo WHERE codigo = '__TOKEN__-A'),
    (SELECT id FROM core.modulo WHERE codigo = '__TOKEN__-B'),
    SYSUTCDATETIME()
);

DECLARE @lock_result int;
EXEC @lock_result = sys.sp_getapplock @Resource = N'__TOKEN__', @LockMode = 'Exclusive', @LockOwner = 'Transaction',
    @LockTimeout = 0;
IF @lock_result < 0
    THROW 51004, 'Readiness lock failed', 1;
WAITFOR DELAY '00:00:30';
COMMIT TRANSACTION;
SELECT 'DSF_COMMITTED';
