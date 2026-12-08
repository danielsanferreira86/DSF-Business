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
SELECT CASE
    WHEN (
        SELECT COUNT(*)
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    ) = 4
        AND (
            SELECT COUNT(*)
            FROM seguranca.usuario
            WHERE categoria_usuario = 3
                AND situacao = 1
                AND posicao_administrativa BETWEEN 1 AND 4
                AND organizacao_id = (
                    SELECT o.id
                    FROM organizacional.organizacao o
                    JOIN core.implantacao i
                        ON i.id = o.implantacao_id
                    WHERE i.codigo = '__TOKEN__'
                        AND o.codigo = '__TOKEN__'
                )
                AND login IN (CONCAT(LOWER('__TOKEN__'), '-base1'), CONCAT(LOWER('__TOKEN__'), '-base2'), CONCAT(LOWER('__TOKEN__'),
                '-base3'), CONCAT(LOWER('__TOKEN__'), '-a'), CONCAT(LOWER('__TOKEN__'), '-b'))
        ) = 4
        AND EXISTS (
            SELECT 1
            FROM seguranca.usuario
            WHERE categoria_usuario = 3
                AND situacao = 1
                AND posicao_administrativa = 4
                AND login = CONCAT(LOWER('__TOKEN__'), '-a')
                AND organizacao_id = (
                    SELECT o.id
                    FROM organizacional.organizacao o
                    JOIN core.implantacao i
                        ON i.id = o.implantacao_id
                    WHERE i.codigo = '__TOKEN__'
                        AND o.codigo = '__TOKEN__'
                )
        )
        AND NOT EXISTS (
            SELECT 1
            FROM seguranca.usuario
            WHERE login = CONCAT(LOWER('__TOKEN__'), '-b')
        )
    THEN '4' ELSE 'DSF_INVALID_COUNT' END;
