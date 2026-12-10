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

BEGIN TRY
    INSERT INTO core.historico_script(
        uuid,
        codigo_script,
        categoria,
        provedor,
        descricao,
        checksum,
        versao_aplicacao,
        iniciado_em_utc,
        finalizado_em_utc,
        duracao_ms,
        resultado,
        correlacao_uuid
    )
    VALUES (
        NEWID(),
        'MI00001',
        1,
        'sqlserver',
        'DSF semantic test',
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        'test',
        '2026-01-01T00:00:00+00:00',
        '2026-01-01T00:00:00+00:00',
        0,
        2,
        NEWID()
    );
    PRINT 'DSF_RESULT|TS12|accepted';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 2601
        OR (
            CHARINDEX(N'''ux_historico_script_mi_sucesso''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            AND CHARINDEX(N'"ux_historico_script_mi_sucesso"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
        )
        THROW;
    PRINT 'DSF_RESULT|TS12|ux_historico_script_mi_sucesso';
END CATCH;
IF @@TRANCOUNT > 0
    ROLLBACK;
PRINT 'DSF_ROLLBACK|TS12';
