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

DECLARE @module bigint;
DECLARE @category bigint;
DECLARE @definition bigint;
DECLARE @installation bigint;
DECLARE @organization bigint;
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
    SET @module = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO core.parametro_categoria (
        codigo,
        nome,
        criado_em_utc
    )
    VALUES (
        CONVERT(nvarchar(36), NEWID()),
        'Fixture',
        SYSUTCDATETIME()
    );
    SET @category = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO core.parametro_definicao (
        modulo_id,
        categoria_id,
        codigo,
        nome,
        tipo_dado,
        obrigatorio,
        sensivel,
        editavel,
        exige_reinicio,
        exige_justificativa,
        criado_em_utc
    )
    VALUES (
        @module,
        @category,
        CONVERT(nvarchar(36), NEWID()),
        'Fixture',
        4,
        0,
        0,
        1,
        0,
        0,
        SYSUTCDATETIME()
    );
    SET @definition = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO core.implantacao (
        uuid,
        codigo,
        descricao,
        situacao,
        criado_em_utc
    )
    VALUES (
        NEWID(),
        CONVERT(nvarchar(36), NEWID()),
        'Fixture',
        1,
        SYSUTCDATETIME()
    );
    SET @installation = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO organizacional.organizacao (
        implantacao_id,
        codigo,
        nome,
        criado_em_utc
    )
    VALUES (
        @installation,
        CONVERT(nvarchar(36), NEWID()),
        'Fixture',
        SYSUTCDATETIME()
    );
    SET @organization = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO core.parametro_escopo (
        parametro_definicao_id,
        tipo_escopo,
        criado_em_utc
    )
    VALUES (
        @definition,
        1,
        SYSUTCDATETIME()
    );

    INSERT INTO core.parametro_valor (
        parametro_definicao_id,
        tipo_escopo,
        implantacao_id,
        organizacao_id,
        valor,
        criado_em_utc
    )
    VALUES (
        @definition,
        1,
        @installation,
        NULL,
        'custom',
        SYSUTCDATETIME()
    );

    BEGIN TRY
        INSERT INTO core.parametro_valor (
            parametro_definicao_id,
            tipo_escopo,
            implantacao_id,
            organizacao_id,
            valor,
            criado_em_utc
        )
        VALUES (
            @definition,
            1,
            @installation,
            NULL,
            'custom',
            SYSUTCDATETIME()
        );
        THROW 51003, 'Unexpected acceptance', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 2601
            OR (
                CHARINDEX(N'''ux_parametro_valor_implantacao''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
                AND CHARINDEX(N'"ux_parametro_valor_implantacao"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            )
            THROW;
    END CATCH;

    BEGIN TRY
        UPDATE core.parametro_valor
        SET organizacao_id = @organization
        WHERE parametro_definicao_id = @definition
            AND tipo_escopo = 1;
        THROW 51003, 'Unexpected acceptance', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 547
            OR (
                CHARINDEX(N'''ck_parametro_valor_contexto''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
                AND CHARINDEX(N'"ck_parametro_valor_contexto"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            )
            THROW;
    END CATCH;

    BEGIN TRY
        INSERT INTO core.parametro_valor (
            parametro_definicao_id,
            tipo_escopo,
            implantacao_id,
            organizacao_id,
            valor,
            criado_em_utc
        )
        VALUES (
            @definition,
            2,
            @installation,
            @organization,
            'custom',
            SYSUTCDATETIME()
        );
        THROW 51003, 'Unexpected acceptance', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 547
            OR (
                CHARINDEX(N'''fk_parametro_valor_escopo''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
                AND CHARINDEX(N'"fk_parametro_valor_escopo"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            )
            THROW;
    END CATCH;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
PRINT 'DSF_RESULT|TS101|accepted';
PRINT 'DSF_ROLLBACK|TS101';
