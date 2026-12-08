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
DELETE
FROM cadastro.pessoa_documento
WHERE pessoa_id IN (
    SELECT id
    FROM cadastro.pessoa
    WHERE codigo = '__TOKEN__'
        AND organizacao_id IN (
            SELECT id
            FROM organizacional.organizacao
            WHERE codigo = '__TOKEN__'
                AND implantacao_id IN (
                    SELECT id
                    FROM core.implantacao
                    WHERE codigo = '__TOKEN__'
                )
        )
);
DELETE
FROM cadastro.pessoa
WHERE id IN (
    SELECT id
    FROM cadastro.pessoa
    WHERE codigo = '__TOKEN__'
        AND organizacao_id IN (
            SELECT id
            FROM organizacional.organizacao
            WHERE codigo = '__TOKEN__'
                AND implantacao_id IN (
                    SELECT id
                    FROM core.implantacao
                    WHERE codigo = '__TOKEN__'
                )
        )
);
DELETE FROM cadastro.tipo_documento
WHERE codigo = '__TOKEN__';
DELETE FROM organizacional.organizacao
WHERE codigo = '__TOKEN__'
    AND implantacao_id IN (
        SELECT id
        FROM core.implantacao
        WHERE codigo = '__TOKEN__'
    );
DELETE FROM core.implantacao
WHERE codigo = '__TOKEN__';
COMMIT;
SELECT CASE WHEN EXISTS (
    SELECT 1
    FROM core.implantacao
    WHERE codigo = '__TOKEN__'
)
        OR EXISTS (
            SELECT 1
            FROM organizacional.organizacao
            WHERE codigo = '__TOKEN__'
        )
        OR EXISTS (
            SELECT 1
            FROM cadastro.pessoa
            WHERE codigo = '__TOKEN__'
        )
        OR EXISTS (
            SELECT 1
            FROM cadastro.tipo_documento
            WHERE codigo = '__TOKEN__'
        ) THEN 'DSF_RESIDUAL' ELSE 'DSF_CLEAN' END;
