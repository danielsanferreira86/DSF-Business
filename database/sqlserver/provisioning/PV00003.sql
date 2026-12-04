
/*
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script       : PV00003
 Categoria    : Provisionamento
 Provedor     : SQL Server
 Descricao    : Configuracao operacional dos bancos DEV e TEST
 Autor        : Daniel S Ferreira
 Data         : 2026-12-04
 Versao       : 1.0.0
 Dependencias : PV00001, PV00002
 Transacional : Nao
 Reexecutavel : Sim
============================================================
*/

USE [master];
GO

SET NOCOUNT ON;

-- 1. Validacao dos bancos

IF (
    SELECT COUNT(*)
    FROM sys.databases
    WHERE name IN (
        N'dsf_business_dev',
        N'dsf_business_test'
    )
      AND state_desc = 'ONLINE'
      AND collation_name = N'Latin1_General_100_CI_AS_SC'
      AND is_read_only = 0
) <> 2
BEGIN
    THROW 50003,
        'Bancos obrigatorios ausentes ou divergentes.',
        1;
END;

IF CONVERT(INT, SERVERPROPERTY('ProductMajorVersion')) < 17
BEGIN
    THROW 50004,
        'Versao do SQL Server incompativel.',
        1;
END;

-- 2. Banco de desenvolvimento

ALTER DATABASE [dsf_business_dev]
    SET COMPATIBILITY_LEVEL = 170;

ALTER DATABASE [dsf_business_dev]
    SET RECOVERY SIMPLE;

ALTER DATABASE [dsf_business_dev]
    SET AUTO_CLOSE OFF;

ALTER DATABASE [dsf_business_dev]
    SET AUTO_SHRINK OFF;

ALTER DATABASE [dsf_business_dev]
    SET AUTO_CREATE_STATISTICS ON;

ALTER DATABASE [dsf_business_dev]
    SET AUTO_UPDATE_STATISTICS ON;

PRINT 'Configuracoes DEV aplicadas.';

-- 3. Banco de testes

ALTER DATABASE [dsf_business_test]
    SET COMPATIBILITY_LEVEL = 170;

ALTER DATABASE [dsf_business_test]
    SET RECOVERY SIMPLE;

ALTER DATABASE [dsf_business_test]
    SET AUTO_CLOSE OFF;

ALTER DATABASE [dsf_business_test]
    SET AUTO_SHRINK OFF;

ALTER DATABASE [dsf_business_test]
    SET AUTO_CREATE_STATISTICS ON;

ALTER DATABASE [dsf_business_test]
    SET AUTO_UPDATE_STATISTICS ON;

PRINT 'Configuracoes TEST aplicadas.';

-- 4. Validacao final

SELECT
    name AS banco,
    state_desc AS situacao,
    collation_name AS collation,
    compatibility_level AS compatibilidade,
    recovery_model_desc AS recuperacao,
    is_auto_close_on AS auto_close,
    is_auto_shrink_on AS auto_shrink,
    is_auto_create_stats_on AS auto_create_statistics,
    is_auto_update_stats_on AS auto_update_statistics
FROM sys.databases
WHERE name IN (
    N'dsf_business_dev',
    N'dsf_business_test'
)
ORDER BY name;
GO
