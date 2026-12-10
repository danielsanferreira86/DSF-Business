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

DECLARE @a bigint;
DECLARE @b bigint;
DECLARE @c bigint;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO core.modulo (
        codigo,
        nome,
        descricao,
        nativo,
        obrigatorio,
        permite_web,
        permite_mobile,
        ativo,
        criado_em_utc
    )
    VALUES (
        CONVERT(nvarchar(36), NEWID()),
        'Fixture',
        'Fixture',
        0,
        0,
        1,
        0,
        1,
        SYSUTCDATETIME()
    );
    SET @a = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO core.modulo (
        codigo,
        nome,
        descricao,
        nativo,
        obrigatorio,
        permite_web,
        permite_mobile,
        ativo,
        criado_em_utc
    )
    VALUES (
        CONVERT(nvarchar(36), NEWID()),
        'Fixture',
        'Fixture',
        0,
        0,
        1,
        0,
        1,
        SYSUTCDATETIME()
    );
    SET @b = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO core.modulo (
        codigo,
        nome,
        descricao,
        nativo,
        obrigatorio,
        permite_web,
        permite_mobile,
        ativo,
        criado_em_utc
    )
    VALUES (
        CONVERT(nvarchar(36), NEWID()),
        'Fixture',
        'Fixture',
        0,
        0,
        1,
        0,
        1,
        SYSUTCDATETIME()
    );
    SET @c = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
    VALUES (@a, @b, SYSUTCDATETIME());
    INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
    VALUES (@b, @c, SYSUTCDATETIME());
    BEGIN TRY
        INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
        VALUES (@c, @a, SYSUTCDATETIME());
        THROW 51003, 'Cycle accepted', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 51191 OR ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2 <> 'ciclo_modulo_dependencia'
            THROW;
    END CATCH;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
PRINT 'DSF_RESULT|TS102|ciclo_modulo_dependencia';
PRINT 'DSF_ROLLBACK|TS102';
