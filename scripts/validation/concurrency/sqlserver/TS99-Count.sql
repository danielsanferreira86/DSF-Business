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

-- Verify all original accounts and both contenders, plus global occupancy.
;
WITH fixture AS (
    SELECT o.id
    FROM organizacional.organizacao o
    JOIN core.implantacao i
        ON i.id = o.implantacao_id
    WHERE i.codigo = '__TOKEN__'
        AND o.codigo = '__TOKEN__'
), contas AS (
    SELECT
        u.login,
        u.situacao,
        u.posicao_administrativa
    FROM seguranca.usuario u
    JOIN fixture f
        ON f.id = u.organizacao_id
    WHERE u.categoria_usuario = 3
)
SELECT CASE
    WHEN (
        SELECT COUNT(*)
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    ) = 4
        AND (
            SELECT COUNT(*)
            FROM contas
        ) = 5
        AND EXISTS (
            SELECT 1
            FROM contas
            WHERE login = CONCAT(LOWER('__TOKEN__'), '-base1')
                AND situacao = 1
                AND posicao_administrativa = 1
        )
        AND EXISTS (
            SELECT 1
            FROM contas
            WHERE login = CONCAT(LOWER('__TOKEN__'), '-base2')
                AND situacao = 1
                AND posicao_administrativa = 2
        )
        AND EXISTS (
            SELECT 1
            FROM contas
            WHERE login = CONCAT(LOWER('__TOKEN__'), '-base3')
                AND situacao = 1
                AND posicao_administrativa = 3
        )
        AND EXISTS (
            SELECT 1
            FROM contas
            WHERE login = CONCAT(LOWER('__TOKEN__'), '-a')
                AND situacao = 1
                AND posicao_administrativa = 4
        )
        AND EXISTS (
            SELECT 1
            FROM contas
            WHERE login = CONCAT(LOWER('__TOKEN__'), '-b')
                AND situacao = 2
                AND posicao_administrativa IS NULL
        )
    THEN 'DSF_REACTIVATION_COUNT|4|1' ELSE 'DSF_INVALID_COUNT' END;
