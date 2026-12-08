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
BEGIN TRY
    BEGIN TRANSACTION;
    IF NOT EXISTS (
        SELECT 1
        FROM core.implantacao
        WHERE codigo = '__TOKEN__'
    )
        THROW 51002, 'Missing fixture', 1;
    INSERT INTO cadastro.pessoa_documento (
        pessoa_id,
        organizacao_id,
        tipo_documento_id,
        estrategia_unicidade,
        numero,
        pais_emissor_id,
        ativo,
        criado_em_utc,
        estado_emissor_chave
    )
    SELECT
        p.id,
        p.organizacao_id,
        t.id,
        2,
        '123',
        NULL,
        1,
        '2026-01-01T00:00:00+00:00',
        COALESCE (NULL, CAST(0 AS BIGINT))
    FROM cadastro.pessoa p
    CROSS JOIN cadastro.tipo_documento t
    WHERE p.codigo = '__TOKEN__'
        AND t.codigo = '__TOKEN__';
    IF @@ROWCOUNT <> 1
        THROW 51003, 'Unexpected fixture row count', 1;
    ROLLBACK TRANSACTION;
    SELECT 'DSF_UNEXPECTED_ACCEPT';
END TRY
BEGIN CATCH
    DECLARE @error_number int = ERROR_NUMBER();
    DECLARE @error_message nvarchar(4000) = ERROR_MESSAGE();
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    IF @error_number = 2601
        AND (
            CHARINDEX(N'''ux_documento_estrategia_2''', @error_message COLLATE Latin1_General_100_BIN2) > 0
            OR CHARINDEX(N'"ux_documento_estrategia_2"', @error_message COLLATE Latin1_General_100_BIN2) > 0
        )
    SELECT 'DSF_EXPECTED_REJECTION|2601|ux_documento_estrategia_2';
    ELSE
    THROW;
END CATCH;
