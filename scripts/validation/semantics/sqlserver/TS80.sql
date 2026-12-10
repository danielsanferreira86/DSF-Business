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
DECLARE @prefixo varchar(36) = CONCAT('dsf_', LOWER(REPLACE(CONVERT(varchar(36), NEWID()), '-', '')));
DECLARE @implantacao bigint;
DECLARE @org_a bigint;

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

    BEGIN TRY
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
            2,
            CONCAT(@prefixo, '-a'),
            'Fixture de seguranca',
            'fixture-inutilizavel',
            1,
            1,
            @criado
        );
        THROW 51003, 'TS80: expected ux_usuario_login', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 2601
            OR (
                CHARINDEX(N'''ux_usuario_login''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
                AND CHARINDEX(N'"ux_usuario_login"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            )
        THROW;
    END CATCH;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

PRINT 'DSF_RESULT|TS80|ux_usuario_login';
PRINT 'DSF_ROLLBACK|TS80';
