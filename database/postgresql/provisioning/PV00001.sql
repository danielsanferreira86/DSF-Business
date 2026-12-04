/*
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script       : PV00001
 Categoria    : Provisionamento
 Provedor     : PostgreSQL
 Descricao    : Criacao do banco de desenvolvimento
 Autor        : Daniel S Ferreira
 Data         : 2026-12-04
 Versao       : 1.0.0
 Dependencias : Nenhuma
 Transacional : Nao
 Reexecutavel : Com verificacao previa
============================================================
*/

-- ETAPA 1: Verificacao previa

SELECT
    current_database() AS banco_conectado,
    EXISTS (
        SELECT 1
        FROM pg_database
        WHERE datname = 'dsf_business_dev'
    ) AS banco_existente;

-- ETAPA 2: Criacao do banco
-- Executar isoladamente, somente se banco_existente = false.
-- Manter o Auto-commit habilitado.

CREATE DATABASE dsf_business_dev
    WITH
    TEMPLATE = template0
    ENCODING = 'UTF8'
    LOCALE_PROVIDER = icu
    ICU_LOCALE = 'pt-BR';

-- ETAPA 3: Validacao do provisionamento

SELECT
    d.oid AS id,
    d.datname AS banco,
    pg_encoding_to_char(d.encoding) AS encoding,
    d.datlocprovider AS provedor_locale,
    d.datlocale AS locale,
    d.datcollversion AS versao_collation,
    d.datallowconn AS permite_conexao
FROM pg_database d
WHERE d.datname = 'dsf_business_dev';

SELECT
    datname AS banco,
    pg_encoding_to_char(encoding) AS encoding,
    datlocprovider AS provedor_locale,
    datlocale AS locale
FROM pg_database
WHERE datname IN (
    'dsf_business_dev',
    'dsf_business_test'
);
