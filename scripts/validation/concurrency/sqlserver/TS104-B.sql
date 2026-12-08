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

-- Require a server-side lock timeout on the competing INSERT before retrying.
SET LOCK_TIMEOUT 5000;
BEGIN TRY
    UPDATE core.capacidade SET ativo = ativo WHERE codigo = 'MULTIORGANIZACAO';
    THROW 51005, 'Expected capability update to wait on module validation', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 1222 THROW;
END CATCH;
IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE core.parametro_definicao SET valor_padrao = valor_padrao WHERE codigo = 'DSF_PRECISAO_QUANTIDADE';
    THROW 51005, 'Expected parameter validation to wait on the catalog fence', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 1222 THROW;
END CATCH;
IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
VALUES (
    (SELECT id FROM core.modulo WHERE codigo = '__TOKEN__-B'),
    (SELECT id FROM core.modulo WHERE codigo = '__TOKEN__-A'),
    SYSUTCDATETIME()
);
    THROW 51005, 'Expected the competing INSERT to wait', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 1222 THROW;
END CATCH;

IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
BEGIN TRANSACTION;
SET LOCK_TIMEOUT 40000;
BEGIN TRY
    INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
VALUES (
    (SELECT id FROM core.modulo WHERE codigo = '__TOKEN__-B'),
    (SELECT id FROM core.modulo WHERE codigo = '__TOKEN__-A'),
    SYSUTCDATETIME()
);
    THROW 51006, 'Expected unique index ciclo_modulo_dependencia', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 51191
        OR ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2 <> 'ciclo_modulo_dependencia'
    THROW;
END CATCH;
ROLLBACK TRANSACTION;
SELECT 'DSF_INSERT_WAIT_OBSERVED';
SELECT 'DSF_EXPECTED_REJECTION|51191|ciclo_modulo_dependencia';
