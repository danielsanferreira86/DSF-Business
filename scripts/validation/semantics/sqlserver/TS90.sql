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

DECLARE @criado datetimeoffset(6) = '2026-01-01T00:00:00+00:00';
DECLARE @posterior datetimeoffset(6) = '2026-01-01T01:00:00+00:00';
DECLARE @prefixo varchar(36) = CONCAT('dsf_', LOWER(REPLACE(CONVERT(varchar(36), NEWID()), '-', '')));
DECLARE @implantacao bigint;
DECLARE @org_a bigint;
DECLARE @usuario_a bigint;
DECLARE @hash_entrada varbinary(max) = HASHBYTES('SHA2_256', CONCAT('fixture-', @prefixo));
DECLARE @token_id bigint;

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
    SET @token_id = CONVERT(bigint, SCOPE_IDENTITY());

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
        THROW 51003, 'TS90: invalid or duplicate digest was accepted', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 2601
            OR (
                CHARINDEX(N'''ux_usuario_token_hash''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
                AND CHARINDEX(N'"ux_usuario_token_hash"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            )
        THROW;
    END CATCH;

    IF (
        SELECT COUNT(*)
        FROM seguranca.usuario_token
        WHERE token_hash = @hash_entrada
    ) <> 1
        OR NOT EXISTS (
            SELECT 1
            FROM seguranca.usuario_token
            WHERE id = @token_id
                AND usuario_id = @usuario_a
                AND token_hash = @hash_entrada
                AND DATALENGTH(token_hash) = 32
        )
        THROW 51004, 'TS90: expected one token with the digest after rejection', 1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

PRINT 'DSF_RESULT|TS90|ux_usuario_token_hash';
PRINT 'DSF_ROLLBACK|TS90';
