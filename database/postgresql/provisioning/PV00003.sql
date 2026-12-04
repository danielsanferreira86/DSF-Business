
/*
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script       : PV00003
 Categoria    : Provisionamento
 Provedor     : PostgreSQL
 Descricao    : Configuracao operacional dos bancos DEV e TEST
 Autor        : Daniel S Ferreira
 Data         : 2026-12-04
 Versao       : 1.0.0
 Dependencias : PV00001, PV00002
 Transacional : Sim
 Reexecutavel : Sim
============================================================
*/

BEGIN;

-- 1. Validacao do ambiente

DO $$
BEGIN
    IF current_database() NOT IN (
        'dsf_business_dev',
        'dsf_business_test'
    ) THEN
        RAISE EXCEPTION
            'Banco nao autorizado: %',
            current_database();
    END IF;

    IF current_setting('server_version_num')::INTEGER
        < 180000 THEN
        RAISE EXCEPTION
            'Versao do PostgreSQL incompativel.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_database
        WHERE datname = current_database()
          AND pg_encoding_to_char(encoding) = 'UTF8'
          AND datlocprovider = 'i'
          AND datlocale = 'pt-BR'
    ) THEN
        RAISE EXCEPTION
            'Configuracao regional divergente.';
    END IF;

    IF (
        SELECT COUNT(*)
        FROM pg_available_extensions
        WHERE name IN ('unaccent', 'pg_trgm')
    ) <> 2 THEN
        RAISE EXCEPTION
            'Extensoes obrigatorias indisponiveis.';
    END IF;
END;
$$;

-- 2. Schema dedicado aos recursos do provedor

CREATE SCHEMA IF NOT EXISTS extensoes;

-- 3. Instalacao das extensoes

CREATE EXTENSION IF NOT EXISTS unaccent
    WITH SCHEMA extensoes;

CREATE EXTENSION IF NOT EXISTS pg_trgm
    WITH SCHEMA extensoes;

-- 4. Validacao da localizacao das extensoes

DO $$
BEGIN
    IF (
        SELECT COUNT(*)
        FROM pg_extension e
        JOIN pg_namespace n
          ON n.oid = e.extnamespace
        WHERE e.extname IN ('unaccent', 'pg_trgm')
          AND n.nspname = 'extensoes'
    ) <> 2 THEN
        RAISE EXCEPTION
            'Extensoes instaladas em schema divergente.';
    END IF;
END;
$$;

-- 5. Configuracao de horario

DO $$
BEGIN
    EXECUTE format(
        'ALTER DATABASE %I SET TimeZone TO %L',
        current_database(),
        'UTC'
    );
END;
$$;

SET TIME ZONE 'UTC';

COMMIT;

-- 6. Validacao final

SELECT
    current_database() AS banco,
    current_setting('server_encoding') AS encoding,
    current_setting('TimeZone') AS fuso_horario;

SELECT
    e.extname AS extensao,
    e.extversion AS versao,
    n.nspname AS schema
FROM pg_extension e
JOIN pg_namespace n
    ON n.oid = e.extnamespace
WHERE e.extname IN (
    'unaccent',
    'pg_trgm'
)
ORDER BY e.extname;
