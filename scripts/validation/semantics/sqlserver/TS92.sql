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
) <> 22 OR EXISTS (
    SELECT 1
    FROM core.implantacao
)
    THROW 51001, 'Unexpected TEST baseline', 1;

DECLARE @criado datetimeoffset(6) = '2026-01-01T00:00:00+00:00';
DECLARE @posterior datetimeoffset(6) = '2026-01-01T01:00:00+00:00';
DECLARE @prefixo varchar(36) = CONCAT('dsf_', LOWER(REPLACE(CONVERT(varchar(36), NEWID()), '-', '')));
DECLARE @implantacao bigint;
DECLARE @org_a bigint;
DECLARE @usuario_a bigint;
DECLARE @hash_entrada varbinary(max) = HASHBYTES('SHA2_256', CONCAT('fixture-', @prefixo));

BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO core.implantacao (
        uuid,
        codigo,
        descricao,
        situacao,
        criado_em_utc
    )
    VALUES (
        NEWID(),
        @prefixo,
        'Fixture de seguranca',
        1,
        @criado
    );
    SET @implantacao = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO organizacional.organizacao (
        implantacao_id,
        codigo,
        nome,
        criado_em_utc
    )
    VALUES (@implantacao, CONCAT(@prefixo, '-a'), 'Fixture de seguranca', @criado);
    SET @org_a = CONVERT(bigint, SCOPE_IDENTITY());

    IF EXISTS (
        SELECT 1
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    )
        THROW 51002, 'Administrative positions must be free before this test', 1;

    INSERT INTO seguranca.usuario (
        organizacao_id,
        pessoa_id,
        categoria_usuario,
        posicao_administrativa,
        login,
        nome_exibicao,
        senha_hash,
        situacao,
        exigir_troca_senha,
        criado_em_utc
    )
    VALUES (
        @org_a,
        NULL,
        3,
        1,
        CONCAT(@prefixo, '-a'),
        'Fixture de seguranca',
        'fixture-inutilizavel',
        1,
        1,
        @criado
    );
    SET @usuario_a = CONVERT(bigint, SCOPE_IDENTITY());

    -- Keep the nonzero 33rd byte in VARBINARY(MAX) until the direct INSERT.
    SET @hash_entrada = @hash_entrada + 0xA5;

    IF DATALENGTH(@hash_entrada) <> 33
        THROW 51004, 'TS92: fixture must contain exactly 33 bytes', 1;

    BEGIN TRY
        INSERT INTO seguranca.usuario_token (
            usuario_id,
            tipo_token,
            token_hash,
            criado_em_utc,
            expira_em_utc
        )
        VALUES (
            @usuario_a,
            1,
            @hash_entrada,
            @criado,
            @posterior
        );
        THROW 51003, 'TS92: invalid or duplicate digest was accepted', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() NOT IN (2628, 8152)
        THROW;
        -- 2628 identifies the column. 8152 is generic when verbose diagnostics are disabled.
        IF ERROR_NUMBER() = 2628
            AND (
                CHARINDEX(N'''token_hash''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
                AND CHARINDEX(N'"token_hash"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            )
            THROW;
    END CATCH;

    IF EXISTS (
        SELECT 1
        FROM seguranca.usuario_token
        WHERE usuario_id = @usuario_a
    )
        THROW 51004, 'TS92: rejected INSERT left a token row', 1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

PRINT 'DSF_RESULT|TS92|token_hash_length_overflow';
PRINT 'DSF_ROLLBACK|TS92';
