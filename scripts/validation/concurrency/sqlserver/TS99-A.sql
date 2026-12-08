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
DECLARE @org_id bigint = (
    SELECT o.id
    FROM organizacional.organizacao o
    JOIN core.implantacao i
        ON i.id = o.implantacao_id
    WHERE i.codigo = '__TOKEN__'
        AND o.codigo = '__TOKEN__'
);
IF @org_id IS NULL
    THROW 51002, 'Missing fixture organization', 1;

UPDATE seguranca.usuario
SET situacao = 1,
    posicao_administrativa = 4
WHERE organizacao_id = @org_id
    AND categoria_usuario = 3
    AND login = CONCAT(LOWER('__TOKEN__'), '-a')
    AND situacao = 2
    AND posicao_administrativa IS NULL;
IF @@ROWCOUNT <> 1
    THROW 51007, 'Expected one inactive contender', 1;

DECLARE @lock_result int;
EXEC @lock_result = sys.sp_getapplock @Resource = N'__TOKEN__', @LockMode = 'Exclusive', @LockOwner = 'Transaction',
    @LockTimeout = 0;
IF @lock_result < 0
    THROW 51004, 'Readiness lock failed', 1;
WAITFOR DELAY '00:00:30';
COMMIT TRANSACTION;
SELECT 'DSF_COMMITTED';
