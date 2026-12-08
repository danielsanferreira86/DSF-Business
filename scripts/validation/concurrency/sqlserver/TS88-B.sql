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

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT 1
    FROM core.implantacao
    WHERE codigo = '__TOKEN__'
)
    THROW 51002, 'Missing fixture', 1;
DECLARE @org_id bigint = (
    SELECT o.id
    FROM organizacional.organizacao o
    JOIN core.implantacao i
        ON i.id = o.implantacao_id
    WHERE i.codigo = '__TOKEN__'
        AND o.codigo = '__TOKEN__'
);
IF @org_id IS NULL
    THROW 51002, 'Missing fixture organization', 1;

-- Require a server-side lock timeout on the competing INSERT before retrying.
SET LOCK_TIMEOUT 5000;
BEGIN TRY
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
        CONCAT(LOWER('__TOKEN__'), '-b'),
        'Fixture de concorrencia',
        'fixture-inutilizavel',
        1,
        1,
        '2026-01-01T00:00:00+00:00'
    );
    THROW 51005, 'Expected the competing INSERT to wait', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 1222 THROW;
END CATCH;

SET LOCK_TIMEOUT 40000;
BEGIN TRY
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
        CONCAT(LOWER('__TOKEN__'), '-b'),
        'Fixture de concorrencia',
        'fixture-inutilizavel',
        1,
        1,
        '2026-01-01T00:00:00+00:00'
    );
    THROW 51006, 'Expected unique index ux_usuario_posicao_admin', 1;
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
SELECT 'DSF_INSERT_WAIT_OBSERVED';
SELECT 'DSF_EXPECTED_REJECTION|2601|ux_usuario_posicao_admin';
