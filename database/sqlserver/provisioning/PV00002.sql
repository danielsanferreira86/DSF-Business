/*
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script       : PV00002
 Categoria    : Provisionamento
 Provedor     : SQL Server
 Descricao    : Criacao do banco de testes automatizados
 Autor        : Daniel S Ferreira
 Data         : 2026-12-04
 Versao       : 1.0.0
 Dependencias : Nenhuma
 Transacional : Nao
 Reexecutavel : Sim
============================================================
*/

USE [master];
GO

SET NOCOUNT ON;

IF NOT EXISTS (
    SELECT 1
    FROM sys.fn_helpcollations()
    WHERE name = N'Latin1_General_100_CI_AS_SC'
)
BEGIN
        THROW 50001,
            'Collation obrigatoria indisponivel.',
            1;
END;

IF DB_ID(N'dsf_business_test') IS NULL
BEGIN
    CREATE DATABASE [dsf_business_test]
    COLLATE Latin1_General_100_CI_AS_SC;

    -- Desabilita o fechamento automatico do banco.
    ALTER DATABASE [dsf_business_test]
    SET AUTO_CLOSE OFF;

    PRINT 'Banco dsf_business_test criado.';
END
ELSE
BEGIN
    PRINT 'Banco dsf_business_test existente. Preservado.';
END;

IF NOT EXISTS (
    SELECT 1
    FROM sys.databases
    WHERE name = N'dsf_business_test'
        AND state_desc = 'ONLINE'
        AND collation_name = N'Latin1_General_100_CI_AS_SC'
)
BEGIN
        THROW 50002,
            'Banco indisponivel ou com configuracao divergente.',
            1;
END;

SELECT
    name AS banco,
    state_desc AS situacao,
    collation_name AS collation,
    compatibility_level AS nivel_compatibilidade,
    recovery_model_desc AS modelo_recuperacao,
    create_date AS data_criacao
FROM sys.databases
WHERE name = N'dsf_business_test';
GO
