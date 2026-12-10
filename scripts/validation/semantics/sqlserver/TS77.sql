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
        CONCAT(@prefixo, '-a1'),
        'Fixture de seguranca',
        'fixture-inutilizavel',
        1,
        1,
        @criado
    );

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
        CONCAT(@prefixo, '-a2'),
        'Fixture de seguranca',
        'fixture-inutilizavel',
        1,
        1,
        @criado
    );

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
        3,
        CONCAT(@prefixo, '-a3'),
        'Fixture de seguranca',
        'fixture-inutilizavel',
        1,
        1,
        @criado
    );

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
        4,
        CONCAT(@prefixo, '-a4'),
        'Fixture de seguranca',
        'fixture-inutilizavel',
        1,
        1,
        @criado
    );

    IF (
        SELECT COUNT(*)
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND situacao = 1
            AND organizacao_id = @org_a
            AND posicao_administrativa BETWEEN 1
        AND 4
    ) <> 4
        THROW 51002, 'Expected all four active contractor administrators', 1;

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
            5,
            CONCAT(@prefixo, '-b'),
            'Fixture de seguranca',
            'fixture-inutilizavel',
            1,
            1,
            @criado
        );
        THROW 51003, 'TS77: expected ck_usuario_posicao_admin', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 547
            OR (
                CHARINDEX(N'''ck_usuario_posicao_admin''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
                AND CHARINDEX(N'"ck_usuario_posicao_admin"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            )
        THROW;
    END CATCH;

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
            4,
            CONCAT(@prefixo, '-b'),
            'Fixture de seguranca',
            'fixture-inutilizavel',
            1,
            1,
            @criado
        );
        THROW 51003, 'TS77: expected ux_usuario_posicao_admin', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 2601
            OR (
                CHARINDEX(N'''ux_usuario_posicao_admin''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
                AND CHARINDEX(N'"ux_usuario_posicao_admin"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            )
        THROW;
    END CATCH;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

PRINT 'DSF_RESULT|TS77|ux_usuario_posicao_admin';
PRINT 'DSF_ROLLBACK|TS77';
