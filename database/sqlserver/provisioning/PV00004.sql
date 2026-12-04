
/*
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script       : PV00004
 Categoria    : Provisionamento
 Provedor     : SQL Server
 Descricao    : Credenciais e permissoes iniciais
 Autor        : Daniel S Ferreira
 Data         : 2026-12-04
 Versao       : 1.0.0
 Dependencias : PV00001, PV00002, PV00003
 Transacional : Sim
 Reexecutavel : Sim
 Execucao     : SQLCMD
============================================================
*/

:ON ERROR EXIT

USE [master];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

IF (
    SELECT COUNT(*)
    FROM sys.databases
    WHERE name IN (
        N'dsf_business_dev',
        N'dsf_business_test'
    )
      AND state_desc = 'ONLINE'
      AND is_read_only = 0
) <> 2
BEGIN
    THROW 50005,
        'Bancos DEV e TEST indisponiveis.',
        1;
END;

BEGIN TRY

    BEGIN TRANSACTION;

    -- 1. Logins de desenvolvimento

    IF SUSER_ID(N'dsf_dev_migrator') IS NULL
    BEGIN
        CREATE LOGIN [dsf_dev_migrator]
        WITH PASSWORD = '$(DSF_DEV_MIGRATOR_PASSWORD)',
             DEFAULT_DATABASE = [dsf_business_dev],
             CHECK_POLICY = ON,
             CHECK_EXPIRATION = OFF;
    END;

    IF SUSER_ID(N'dsf_dev_app') IS NULL
    BEGIN
        CREATE LOGIN [dsf_dev_app]
        WITH PASSWORD = '$(DSF_DEV_APP_PASSWORD)',
             DEFAULT_DATABASE = [dsf_business_dev],
             CHECK_POLICY = ON,
             CHECK_EXPIRATION = OFF;
    END;

    -- 2. Logins de testes

    IF SUSER_ID(N'dsf_test_migrator') IS NULL
    BEGIN
        CREATE LOGIN [dsf_test_migrator]
        WITH PASSWORD = '$(DSF_TEST_MIGRATOR_PASSWORD)',
             DEFAULT_DATABASE = [dsf_business_test],
             CHECK_POLICY = ON,
             CHECK_EXPIRATION = OFF;
    END;

    IF SUSER_ID(N'dsf_test_app') IS NULL
    BEGIN
        CREATE LOGIN [dsf_test_app]
        WITH PASSWORD = '$(DSF_TEST_APP_PASSWORD)',
             DEFAULT_DATABASE = [dsf_business_test],
             CHECK_POLICY = ON,
             CHECK_EXPIRATION = OFF;
    END;

    -- 3. Usuarios e roles DEV

    USE [dsf_business_dev];

    IF DATABASE_PRINCIPAL_ID(N'dsf_migrator') IS NULL
        CREATE ROLE [dsf_migrator];

    IF DATABASE_PRINCIPAL_ID(N'dsf_app') IS NULL
        CREATE ROLE [dsf_app];

    IF DATABASE_PRINCIPAL_ID(N'dsf_dev_migrator') IS NULL
        CREATE USER [dsf_dev_migrator]
            FOR LOGIN [dsf_dev_migrator];

    IF DATABASE_PRINCIPAL_ID(N'dsf_dev_app') IS NULL
        CREATE USER [dsf_dev_app]
            FOR LOGIN [dsf_dev_app];

    IF IS_ROLEMEMBER(
        N'dsf_migrator',
        N'dsf_dev_migrator'
    ) <> 1
        ALTER ROLE [dsf_migrator]
            ADD MEMBER [dsf_dev_migrator];

    IF IS_ROLEMEMBER(
        N'dsf_app',
        N'dsf_dev_app'
    ) <> 1
        ALTER ROLE [dsf_app]
            ADD MEMBER [dsf_dev_app];

    GRANT CONNECT TO [dsf_migrator];
    GRANT CONNECT TO [dsf_app];

    GRANT CREATE SCHEMA TO [dsf_migrator];
    GRANT CREATE TABLE TO [dsf_migrator];
    GRANT CREATE VIEW TO [dsf_migrator];
    GRANT CREATE PROCEDURE TO [dsf_migrator];
    GRANT CREATE FUNCTION TO [dsf_migrator];

    -- 4. Usuarios e roles TEST

    USE [dsf_business_test];

    IF DATABASE_PRINCIPAL_ID(N'dsf_migrator') IS NULL
        CREATE ROLE [dsf_migrator];

    IF DATABASE_PRINCIPAL_ID(N'dsf_app') IS NULL
        CREATE ROLE [dsf_app];

    IF DATABASE_PRINCIPAL_ID(N'dsf_test_migrator') IS NULL
        CREATE USER [dsf_test_migrator]
            FOR LOGIN [dsf_test_migrator];

    IF DATABASE_PRINCIPAL_ID(N'dsf_test_app') IS NULL
        CREATE USER [dsf_test_app]
            FOR LOGIN [dsf_test_app];

    IF IS_ROLEMEMBER(
        N'dsf_migrator',
        N'dsf_test_migrator'
    ) <> 1
        ALTER ROLE [dsf_migrator]
            ADD MEMBER [dsf_test_migrator];

    IF IS_ROLEMEMBER(
        N'dsf_app',
        N'dsf_test_app'
    ) <> 1
        ALTER ROLE [dsf_app]
            ADD MEMBER [dsf_test_app];

    GRANT CONNECT TO [dsf_migrator];
    GRANT CONNECT TO [dsf_app];

    GRANT CREATE SCHEMA TO [dsf_migrator];
    GRANT CREATE TABLE TO [dsf_migrator];
    GRANT CREATE VIEW TO [dsf_migrator];
    GRANT CREATE PROCEDURE TO [dsf_migrator];
    GRANT CREATE FUNCTION TO [dsf_migrator];

    COMMIT TRANSACTION;

    PRINT 'Credenciais e roles DSF preparadas.';

END TRY
BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO
