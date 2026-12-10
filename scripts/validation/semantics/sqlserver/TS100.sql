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
        4,
        'abcdefghijklmnopqrstuvwxyz0123456789._-',
        'Fixture de vagas administrativas',
        'fixture-inutilizavel',
        4,
        1,
        @criado
    );
    SET @usuario_a = CONVERT(bigint, SCOPE_IDENTITY());

    DECLARE @cases TABLE (id int IDENTITY, candidate nvarchar(100));
    INSERT INTO @cases (candidate) VALUES (N''), (N' '), (N' a'), (N'a '), (N'a b'),
        (N'A'), (NCHAR(233)), (N'a@b'), (N'a/b'), (NCHAR(9)), (N'a' + NCHAR(0));
    DECLARE @i int = 1, @candidate nvarchar(100);
    WHILE @i <= (SELECT COUNT(*) FROM @cases)
    BEGIN
        SELECT @candidate = candidate FROM @cases WHERE id = @i;
        BEGIN TRY
            UPDATE seguranca.usuario SET login = @candidate WHERE id = @usuario_a;
            THROW 51003, 'TS100: expected ck_usuario_login', 1;
        END TRY
        BEGIN CATCH
            IF ERROR_NUMBER() <> 547 OR (
                CHARINDEX(N'''ck_usuario_login''', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
                AND CHARINDEX(N'"ck_usuario_login"', ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2) = 0
            ) THROW;
        END CATCH;
        SET @i += 1;
    END;
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

PRINT 'DSF_RESULT|TS100|accepted';
PRINT 'DSF_ROLLBACK|TS100';
