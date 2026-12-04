
/*
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script       : PV00005
 Categoria    : Provisionamento
 Provedor     : SQL Server
 Descricao    : Validacao do provisionamento DEV e TEST
 Autor        : Daniel S Ferreira
 Data         : 2026-12-04
 Versao       : 1.0.0
 Dependencias : PV00001, PV00002, PV00003, PV00004
 Transacional : Nao
 Reexecutavel : Sim
 Somente leitura: Sim
============================================================
*/

USE [master];
GO

SET NOCOUNT ON;

DECLARE @Resultado TABLE (
    codigo VARCHAR(10),
    ambiente VARCHAR(10),
    descricao NVARCHAR(250),
    resultado VARCHAR(15)
);

-- 1. Validacao dos bancos

INSERT INTO @Resultado
SELECT
    'VAL-001',
    ambiente,
    N'Existencia do banco',
    CASE
        WHEN DB_ID(banco) IS NOT NULL
        THEN 'APROVADO'
        ELSE 'REPROVADO'
    END
FROM (
    VALUES
        ('DEV', 'dsf_business_dev'),
        ('TEST', 'dsf_business_test')
) AS ambientes(ambiente, banco);

-- 2. Disponibilidade

INSERT INTO @Resultado
SELECT
    'VAL-002',
    CASE name
        WHEN 'dsf_business_dev' THEN 'DEV'
        ELSE 'TEST'
    END,
    N'Banco online e disponivel para escrita',
    CASE
        WHEN state_desc = 'ONLINE'
         AND is_read_only = 0
        THEN 'APROVADO'
        ELSE 'REPROVADO'
    END
FROM sys.databases
WHERE name IN (
    'dsf_business_dev',
    'dsf_business_test'
);

-- 3. Collation

INSERT INTO @Resultado
SELECT
    'VAL-003',
    CASE name
        WHEN 'dsf_business_dev' THEN 'DEV'
        ELSE 'TEST'
    END,
    N'Collation padronizada',
    CASE
        WHEN collation_name =
            'Latin1_General_100_CI_AS_SC'
        THEN 'APROVADO'
        ELSE 'REPROVADO'
    END
FROM sys.databases
WHERE name IN (
    'dsf_business_dev',
    'dsf_business_test'
);

-- 4. Compatibilidade

INSERT INTO @Resultado
SELECT
    'VAL-004',
    CASE name
        WHEN 'dsf_business_dev' THEN 'DEV'
        ELSE 'TEST'
    END,
    N'Nivel de compatibilidade 170',
    CASE
        WHEN compatibility_level = 170
        THEN 'APROVADO'
        ELSE 'REPROVADO'
    END
FROM sys.databases
WHERE name IN (
    'dsf_business_dev',
    'dsf_business_test'
);

-- 5. Configuracoes operacionais

INSERT INTO @Resultado
SELECT
    'VAL-005',
    CASE name
        WHEN 'dsf_business_dev' THEN 'DEV'
        ELSE 'TEST'
    END,
    N'Configuracoes operacionais padronizadas',
    CASE
        WHEN recovery_model_desc = 'SIMPLE'
         AND is_auto_close_on = 0
         AND is_auto_shrink_on = 0
         AND is_auto_create_stats_on = 1
         AND is_auto_update_stats_on = 1
        THEN 'APROVADO'
        ELSE 'REPROVADO'
    END
FROM sys.databases
WHERE name IN (
    'dsf_business_dev',
    'dsf_business_test'
);

-- 6. Credenciais tecnicas

INSERT INTO @Resultado
SELECT
    'VAL-006',
    ambiente,
    CONCAT(N'Login: ', login),
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM sys.server_principals p
            WHERE p.name = credenciais.login
              AND p.type = 'S'
              AND p.is_disabled = 0
        )
        THEN 'APROVADO'
        ELSE 'REPROVADO'
    END
FROM (
    VALUES
        ('DEV', 'dsf_dev_migrator'),
        ('DEV', 'dsf_dev_app'),
        ('TEST', 'dsf_test_migrator'),
        ('TEST', 'dsf_test_app')
) AS credenciais(ambiente, login);

-- 7. Roles administrativas de servidor

INSERT INTO @Resultado
SELECT
    'VAL-007',
    ambiente,
    CONCAT(N'Roles administrativas: ', login),
    CASE
        WHEN SUSER_ID(login) IS NULL
        THEN 'REPROVADO'
        WHEN EXISTS (
            SELECT 1
            FROM sys.server_principals r
            WHERE r.type = 'R'
              AND r.name <> 'public'
              AND IS_SRVROLEMEMBER(
                  r.name, credenciais.login
              ) = 1
        )
        THEN 'REPROVADO'
        ELSE 'APROVADO'
    END
FROM (
    VALUES
        ('DEV', 'dsf_dev_migrator'),
        ('DEV', 'dsf_dev_app'),
        ('TEST', 'dsf_test_migrator'),
        ('TEST', 'dsf_test_app')
) AS credenciais(ambiente, login);

-- 8. Validacoes complementares

INSERT INTO @Resultado
VALUES
    ('VAL-008', 'GERAL',
     N'Roles internas dos bancos', 'PENDENTE'),
    ('VAL-009', 'GERAL',
     N'Vinculacao das credenciais', 'PENDENTE'),
    ('VAL-010', 'GERAL',
     N'Permissoes efetivas da aplicacao', 'PENDENTE'),
    ('VAL-011', 'GERAL',
     N'Testes reais de isolamento', 'PENDENTE');

-- 9. Recursos de pesquisa textual

INSERT INTO @Resultado
VALUES (
    'VAL-012',
    'GERAL',
    N'Collation de pesquisa sem acentos',
    CASE
        WHEN N'João' COLLATE Latin1_General_100_CI_AI_SC
           = N'joao' COLLATE Latin1_General_100_CI_AI_SC
        THEN 'APROVADO'
        ELSE 'REPROVADO'
    END
);

-- 10. Relatorio detalhado

SELECT
    codigo,
    ambiente,
    descricao,
    resultado
FROM @Resultado
ORDER BY codigo, ambiente, descricao;

-- 11. Totalizadores

SELECT
    COUNT(*) AS total_validacoes,
    SUM(CASE WHEN resultado = 'APROVADO'
        THEN 1 ELSE 0 END) AS aprovadas,
    SUM(CASE WHEN resultado = 'REPROVADO'
        THEN 1 ELSE 0 END) AS reprovadas,
    SUM(CASE WHEN resultado = 'PENDENTE'
        THEN 1 ELSE 0 END) AS pendentes
FROM @Resultado;

IF EXISTS (
    SELECT 1
    FROM @Resultado
    WHERE resultado = 'REPROVADO'
)
BEGIN
    THROW 50006,
        'Provisionamento com divergencias.',
        1;
END;

PRINT 'Validacao inicial concluida.';
PRINT 'Verifique as validacoes complementares.';
GO
