
/*
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script       : PV00004
 Categoria    : Provisionamento
 Provedor     : PostgreSQL
 Descricao    : Credenciais e permissoes iniciais
 Autor        : Daniel S Ferreira
 Data         : 2026-12-04
 Versao       : 1.0.0
 Dependencias : PV00001, PV00002, PV00003
 Transacional : Por fase
 Reexecutavel : Sim
 Execucao     : psql
============================================================
*/

\set ON_ERROR_STOP on
\set ECHO none

-- Carregamento das credenciais temporarias

\getenv DSF_DEV_MIGRATOR_PASSWORD DSF_DEV_MIGRATOR_PASSWORD
\getenv DSF_DEV_APP_PASSWORD DSF_DEV_APP_PASSWORD
\getenv DSF_TEST_MIGRATOR_PASSWORD DSF_TEST_MIGRATOR_PASSWORD
\getenv DSF_TEST_APP_PASSWORD DSF_TEST_APP_PASSWORD

-- Validacao das variaveis obrigatorias

\if :{?DSF_DEV_MIGRATOR_PASSWORD}
\else
    \echo ERRO: Credencial DEV MIGRATOR ausente.
    SELECT 1 / 0;
\endif

\if :{?DSF_DEV_APP_PASSWORD}
\else
    \echo ERRO: Credencial DEV APP ausente.
    SELECT 1 / 0;
\endif

\if :{?DSF_TEST_MIGRATOR_PASSWORD}
\else
    \echo ERRO: Credencial TEST MIGRATOR ausente.
    SELECT 1 / 0;
\endif

\if :{?DSF_TEST_APP_PASSWORD}
\else
    \echo ERRO: Credencial TEST APP ausente.
    SELECT 1 / 0;
\endif

\connect postgres

BEGIN;

-- 1. Validacao dos bancos

DO $$
BEGIN
    IF (
        SELECT COUNT(*)
        FROM pg_database
        WHERE datname IN (
            'dsf_business_dev',
            'dsf_business_test'
        )
          AND datallowconn
    ) <> 2 THEN
        RAISE EXCEPTION
            'Bancos DEV e TEST indisponiveis.';
    END IF;
END;
$$;

-- 2. Roles de permissoes

SELECT format('CREATE ROLE %I NOLOGIN', nome)
FROM (
    VALUES
        ('dsf_dev_migrator_role'),
        ('dsf_dev_app_role'),
        ('dsf_test_migrator_role'),
        ('dsf_test_app_role')
) AS roles(nome)
WHERE NOT EXISTS (
    SELECT 1
    FROM pg_roles
    WHERE rolname = roles.nome
)
\gexec

-- 3. Credenciais DEV

SELECT format(
    'CREATE ROLE %I LOGIN NOSUPERUSER NOCREATEDB
     NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD %L',
    'dsf_dev_migrator',
    :'DSF_DEV_MIGRATOR_PASSWORD'
)
WHERE NOT EXISTS (
    SELECT 1 FROM pg_roles
    WHERE rolname = 'dsf_dev_migrator'
)
\gexec

SELECT format(
    'CREATE ROLE %I LOGIN NOSUPERUSER NOCREATEDB
     NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD %L',
    'dsf_dev_app',
    :'DSF_DEV_APP_PASSWORD'
)
WHERE NOT EXISTS (
    SELECT 1 FROM pg_roles
    WHERE rolname = 'dsf_dev_app'
)
\gexec

-- 4. Credenciais TEST

SELECT format(
    'CREATE ROLE %I LOGIN NOSUPERUSER NOCREATEDB
     NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD %L',
    'dsf_test_migrator',
    :'DSF_TEST_MIGRATOR_PASSWORD'
)
WHERE NOT EXISTS (
    SELECT 1 FROM pg_roles
    WHERE rolname = 'dsf_test_migrator'
)
\gexec

SELECT format(
    'CREATE ROLE %I LOGIN NOSUPERUSER NOCREATEDB
     NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD %L',
    'dsf_test_app',
    :'DSF_TEST_APP_PASSWORD'
)
WHERE NOT EXISTS (
    SELECT 1 FROM pg_roles
    WHERE rolname = 'dsf_test_app'
)
\gexec

-- 5. Vinculacao das roles

-- 5. Vinculacao das roles

GRANT dsf_dev_migrator_role
    TO dsf_dev_migrator
    WITH INHERIT TRUE, SET FALSE, ADMIN FALSE;

GRANT dsf_dev_app_role
    TO dsf_dev_app
    WITH INHERIT TRUE, SET FALSE, ADMIN FALSE;

GRANT dsf_test_migrator_role
    TO dsf_test_migrator
    WITH INHERIT TRUE, SET FALSE, ADMIN FALSE;

GRANT dsf_test_app_role
    TO dsf_test_app
    WITH INHERIT TRUE, SET FALSE, ADMIN FALSE;

-- 6. Isolamento dos bancos DSF

REVOKE ALL ON DATABASE dsf_business_dev FROM PUBLIC;
REVOKE ALL ON DATABASE dsf_business_test FROM PUBLIC;

GRANT CONNECT, CREATE ON DATABASE dsf_business_dev
    TO dsf_dev_migrator_role;

GRANT CONNECT ON DATABASE dsf_business_dev
    TO dsf_dev_app_role;

GRANT CONNECT, CREATE ON DATABASE dsf_business_test
    TO dsf_test_migrator_role;

GRANT CONNECT ON DATABASE dsf_business_test
    TO dsf_test_app_role;

COMMIT;

-- 7. Configuracao interna DEV

\connect dsf_business_dev

BEGIN;

REVOKE CREATE ON SCHEMA public FROM PUBLIC;

GRANT USAGE ON SCHEMA extensoes
    TO dsf_dev_migrator_role, dsf_dev_app_role;

COMMIT;

-- 8. Configuracao interna TEST

\connect dsf_business_test

BEGIN;

REVOKE CREATE ON SCHEMA public FROM PUBLIC;

GRANT USAGE ON SCHEMA extensoes
    TO dsf_test_migrator_role, dsf_test_app_role;

COMMIT;

-- 9. Limpeza das credenciais temporarias

\unset DSF_DEV_MIGRATOR_PASSWORD
\unset DSF_DEV_APP_PASSWORD
\unset DSF_TEST_MIGRATOR_PASSWORD
\unset DSF_TEST_APP_PASSWORD

\echo Provisionamento PostgreSQL concluido.
