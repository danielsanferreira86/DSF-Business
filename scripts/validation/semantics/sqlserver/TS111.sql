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
DECLARE @usuario_a bigint;
DECLARE @perfil bigint;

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

    INSERT INTO seguranca.perfil (
        organizacao_id,
        codigo,
        nome,
        nativo,
        protegido,
        criado_em_utc
    )
    VALUES (
        @org_a,
        CONCAT('custom_', @prefixo),
        'Fixture de seguranca',
        0,
        0,
        @criado
    );
    SET @perfil = CONVERT(bigint, SCOPE_IDENTITY());

    INSERT INTO seguranca.usuario_perfil (
        usuario_id,
        perfil_id,
        ativo,
        criado_em_utc
    )
    VALUES (@usuario_a, @perfil, 1, @criado);

    IF (SELECT COUNT(*) FROM seguranca.perfil WHERE organizacao_id IS NULL AND nativo = 1
        AND protegido = 1 AND ativo = 1 AND codigo IN ('DSF_IMPLANTADOR', 'DSF_ADMINISTRADOR')) <> 2
        THROW 51003, 'Expected protected native profiles', 1;

    DECLARE @permissao bigint;
    INSERT INTO seguranca.permissao (modulo_id, codigo, nome, permite_web, permite_mobile, sensivel, delegavel, privilegio_nativo, ativo)
    SELECT id, @prefixo, 'Fixture', 1, 0, 0, 1, 0, 1 FROM core.modulo WHERE codigo = 'DSF_CORE';
    IF @@ROWCOUNT <> 1 THROW 51003, 'Expected seeded module', 1;
    SET @permissao = CONVERT(bigint, SCOPE_IDENTITY());
    INSERT INTO seguranca.perfil_permissao (perfil_id, permissao_id, ativo, criado_em_utc)
    VALUES (@perfil, @permissao, 1, @criado);

    UPDATE seguranca.perfil SET codigo = CONCAT('v_', @prefixo) WHERE id = @perfil;
    IF @@ROWCOUNT <> 1 THROW 51003, 'Profile missing', 1;
    IF NOT EXISTS (
        SELECT 1 FROM seguranca.usuario_perfil up
        JOIN seguranca.perfil_permissao pp ON pp.perfil_id = up.perfil_id
        JOIN seguranca.permissao p ON p.id = pp.permissao_id
        WHERE up.usuario_id = @usuario_a AND up.perfil_id = @perfil AND pp.permissao_id = @permissao
            AND up.ativo = 1 AND pp.ativo = 1 AND p.ativo = 1 AND p.delegavel = 1
    ) THROW 51003, 'Links or permission changed', 1;
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    THROW;
END CATCH;
PRINT 'DSF_RESULT|TS111|vinculos_verificados';
PRINT 'DSF_ROLLBACK|TS111';
