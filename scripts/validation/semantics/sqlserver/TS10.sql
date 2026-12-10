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
) <> 24 OR EXISTS (
    SELECT 1
    FROM core.implantacao
)
    THROW 51001, 'Unexpected TEST baseline', 1;
BEGIN TRANSACTION;
INSERT INTO core.implantacao (
    uuid,
    codigo,
    descricao,
    situacao,
    criado_em_utc
)
VALUES (
    NEWID(),
    'DSF-SEMANTIC-TEST',
    'DSF semantic test',
    1,
    '2026-01-01T00:00:00+00:00'
);
BEGIN TRY
    INSERT INTO core.implantacao(
        uuid,
        codigo,
        descricao,
        situacao,
        criado_em_utc
    )
    VALUES (
        NEWID(),
        'DSF-SEMANTIC-TEST-2',
        'DSF semantic test',
        1,
        '2026-01-01T00:00:00+00:00'
    );
    PRINT 'DSF_RESULT|TS10|accepted';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 2601
        OR (
            CHARINDEX(N'''ux_implantacao_singleton''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            AND CHARINDEX(N'"ux_implantacao_singleton"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
        )
        THROW;
    PRINT 'DSF_RESULT|TS10|ux_implantacao_singleton';
END CATCH;
IF @@TRANCOUNT > 0
    ROLLBACK;
PRINT 'DSF_ROLLBACK|TS10';
