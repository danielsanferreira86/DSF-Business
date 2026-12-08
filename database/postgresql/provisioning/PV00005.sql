/*
============================================================
 DSF BUSINESS STARTER KIT
============================================================
 Script       : PV00005
 Categoria    : Provisionamento
 Provedor     : PostgreSQL
 Descricao    : Validacao do provisionamento DEV e TEST
 Autor        : Daniel S Ferreira
 Data         : 2026-12-04
 Versao       : 1.0.0
 Dependencias : PV00001, PV00002, PV00003, PV00004
 Transacional : Sim
 Reexecutavel : Sim
 Somente leitura: Sim
============================================================
*/

BEGIN TRANSACTION READ ONLY;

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
END;
$$;

-- 2. Relatorio de validacao

WITH ambiente AS (
    SELECT
    CASE current_database()
        WHEN 'dsf_business_dev' THEN 'dev'
        ELSE 'test'
    END AS nome
),
    credenciais AS (
        SELECT
    'dsf_' || nome || '_migrator' AS login,
    'dsf_' || nome || '_migrator_role' AS role_nome
        FROM ambiente

        UNION ALL

        SELECT
    'dsf_' || nome || '_app',
    'dsf_' || nome || '_app_role'
        FROM ambiente
    ),
    validacoes AS (

    -- Existencia dos bancos

        SELECT
            'VAL-001' AS codigo,
            'Existencia dos bancos DEV e TEST' AS descricao,
            (
                SELECT COUNT(*) = 2
                FROM pg_database
                WHERE datname IN (
            'dsf_business_dev',
            'dsf_business_test'
        )
            ) AS aprovado

        UNION ALL

        SELECT
            'VAL-002',
            'Disponibilidade dos bancos',
            (
                SELECT COUNT(*) = 2
                FROM pg_database
                WHERE datname IN (
            'dsf_business_dev',
            'dsf_business_test'
        )
                    AND datallowconn
            )

        UNION ALL

        SELECT
            'VAL-003',
            'Encoding UTF8 e locale ICU pt-BR',
            EXISTS (
                SELECT 1
                FROM pg_database
                WHERE datname = current_database()
                    AND pg_encoding_to_char(encoding) = 'UTF8'
                    AND datlocprovider = 'i'
                    AND datlocale = 'pt-BR'
            )

        UNION ALL

        SELECT
            'VAL-004',
            'PostgreSQL 18 ou superior',
            current_setting('server_version_num')::INTEGER
    >= 180000

        UNION ALL

        SELECT
            'VAL-005',
            'Fuso horario da conexao UTC',
            current_setting('TimeZone') = 'UTC'

        UNION ALL

        SELECT
            'VAL-006',
            'Credencial: ' || c.login,
            EXISTS (
                SELECT 1
                FROM pg_roles r
                WHERE r.rolname = c.login
                    AND r.rolcanlogin
            )
        FROM credenciais c

        UNION ALL

        SELECT
            'VAL-007',
            'Atributos administrativos: ' || c.login,
            EXISTS (
                SELECT 1
                FROM pg_roles r
                WHERE r.rolname = c.login
                    AND NOT r.rolsuper
                    AND NOT r.rolcreatedb
                    AND NOT r.rolcreaterole
                    AND NOT r.rolreplication
                    AND NOT r.rolbypassrls
            )
        FROM credenciais c

        UNION ALL

        SELECT
            'VAL-008',
            'Role: ' || c.role_nome,
            EXISTS (
                SELECT 1
                FROM pg_roles r
                WHERE r.rolname = c.role_nome
                    AND NOT r.rolcanlogin
            )
        FROM credenciais c

        UNION ALL

        SELECT
            'VAL-009',
            'Vinculacao: ' || c.login,
            EXISTS (
                SELECT 1
                FROM pg_auth_members m
                JOIN pg_roles r
                    ON r.oid = m.roleid
                JOIN pg_roles u
                    ON u.oid = m.member
                WHERE r.rolname = c.role_nome
                    AND u.rolname = c.login
                    AND m.inherit_option
                    AND NOT m.admin_option
            )
        FROM credenciais c

        UNION ALL

        SELECT
            'VAL-010',
            'Permissoes iniciais da aplicacao',
            CASE
        WHEN EXISTS (
            SELECT 1
            FROM pg_roles
            WHERE rolname = 'dsf_' || a.nome || '_app'
        )
        THEN
        has_database_privilege(
            'dsf_' || a.nome || '_app',
            current_database(),
            'CONNECT'
        )
        AND NOT has_database_privilege(
            'dsf_' || a.nome || '_app',
            current_database(),
            'CREATE'
        )
        AND NOT has_schema_privilege(
            'dsf_' || a.nome || '_app',
            'public',
            'CREATE'
        )
        ELSE FALSE
    END
        FROM ambiente a

        UNION ALL

        SELECT
            'VAL-011',
            'Isolamento entre ambientes: ' || c.login,
            CASE
        WHEN EXISTS (
            SELECT 1
            FROM pg_roles
            WHERE rolname = c.login
        )
        THEN NOT has_database_privilege(
            c.login,
            CASE current_database()
                WHEN 'dsf_business_dev'
                THEN 'dsf_business_test'
                ELSE 'dsf_business_dev'
            END,
            'CONNECT'
        )
        ELSE FALSE
    END
        FROM credenciais c
        WHERE EXISTS (
            SELECT 1
            FROM pg_database
            WHERE datname =
        CASE current_database()
            WHEN 'dsf_business_dev'
            THEN 'dsf_business_test'
            ELSE 'dsf_business_dev'
        END
        )

        UNION ALL

        SELECT
    'VAL-012',
    'Extensoes unaccent e pg_trgm',
    (
        SELECT COUNT(*) = 2
        FROM pg_extension e
        JOIN pg_namespace n
            ON n.oid = e.extnamespace
        WHERE e.extname IN (
            'unaccent',
            'pg_trgm'
        )
            AND n.nspname = 'extensoes'
    )
    )
SELECT
    codigo,
    UPPER((
        SELECT nome
        FROM ambiente
    )) AS ambiente,
    descricao,
    CASE
    WHEN aprovado IS TRUE THEN 'APROVADO'
    ELSE 'REPROVADO'
END AS resultado,
    COUNT(*) OVER () AS total_validacoes,
    COUNT(*) FILTER (
    WHERE aprovado IS TRUE
) OVER () AS total_aprovadas,
    COUNT(*) FILTER (
    WHERE aprovado IS NOT TRUE
) OVER () AS total_reprovadas
FROM validacoes
ORDER BY codigo,
    descricao;

COMMIT;
