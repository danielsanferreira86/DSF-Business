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
) <> 25 OR EXISTS (
    SELECT 1
    FROM core.implantacao
)
    THROW 51001, 'Unexpected TEST baseline', 1;

DECLARE @criado datetimeoffset(6) = '2026-01-01T00:00:00+00:00';
DECLARE @prefixo varchar(36) = CONCAT('dsf_', LOWER(REPLACE(CONVERT(varchar(36), NEWID()), '-', '')));
DECLARE @implantacao bigint;
DECLARE @org_id bigint;
DECLARE @usuario_a bigint;

BEGIN TRANSACTION;
BEGIN TRY
    IF EXISTS (
        SELECT 1
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    )
    THROW 51004, 'Administrative positions must be free before this test', 1;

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
        'Fixture de vagas administrativas',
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
    VALUES (@implantacao, @prefixo, 'Fixture de vagas administrativas', @criado);
    SET @org_id = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO seguranca.usuario (
        organizacao_id,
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
        @org_id,
        3,
        1,
        CONCAT(@prefixo, '-base1'),
        'Fixture de vagas administrativas',
        'fixture-inutilizavel',
        1,
        1,
        @criado
    );

    INSERT INTO seguranca.usuario (
        organizacao_id,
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
        @org_id,
        3,
        2,
        CONCAT(@prefixo, '-base2'),
        'Fixture de vagas administrativas',
        'fixture-inutilizavel',
        1,
        1,
        @criado
    );

    INSERT INTO seguranca.usuario (
        organizacao_id,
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
        @org_id,
        3,
        3,
        CONCAT(@prefixo, '-base3'),
        'Fixture de vagas administrativas',
        'fixture-inutilizavel',
        1,
        1,
        @criado
    );

    INSERT INTO seguranca.usuario (
        organizacao_id,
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
        @org_id,
        3,
        NULL,
        CONCAT(@prefixo, '-a'),
        'Fixture de vagas administrativas',
        'fixture-inutilizavel',
        2,
        1,
        @criado
    );
    SET @usuario_a = CONVERT(bigint, SCOPE_IDENTITY());

    IF (
        SELECT COUNT(*)
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    ) <> 3
        THROW 51004, 'Expected 3 occupied contractor positions', 1;

    BEGIN TRY
        UPDATE seguranca.usuario
        SET situacao = 1
        WHERE id = @usuario_a
            AND organizacao_id = @org_id
            AND categoria_usuario = 3;
        THROW 51003, 'TS98: expected ck_usuario_posicao_admin', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 547
            OR (
                CHARINDEX(N'''ck_usuario_posicao_admin''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
                AND CHARINDEX(N'"ck_usuario_posicao_admin"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            )
        THROW;
    END CATCH;

    IF NOT EXISTS (
        SELECT 1
        FROM seguranca.usuario
        WHERE id = @usuario_a
            AND organizacao_id = @org_id
            AND categoria_usuario = 3
            AND situacao = 2
            AND posicao_administrativa IS NULL
    )
        THROW 51004, 'Unexpected fixture state or administrative position', 1;

    UPDATE seguranca.usuario
    SET situacao = 1,
        posicao_administrativa = 4
    WHERE id = @usuario_a
        AND organizacao_id = @org_id
        AND categoria_usuario = 3;
    IF @@ROWCOUNT <> 1
        THROW 51004, 'Fixture UPDATE missed its row', 1;

    IF NOT EXISTS (
        SELECT 1
        FROM seguranca.usuario
        WHERE id = @usuario_a
            AND organizacao_id = @org_id
            AND categoria_usuario = 3
            AND situacao = 1
            AND posicao_administrativa = 4
    )
        THROW 51004, 'Unexpected fixture state or administrative position', 1;

    IF (
        SELECT COUNT(*)
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    ) <> 4
        THROW 51004, 'Expected 4 occupied contractor positions', 1;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

PRINT 'DSF_RESULT|TS98|accepted';
PRINT 'DSF_ROLLBACK|TS98';
