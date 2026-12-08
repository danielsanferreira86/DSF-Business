BEGIN;
SET LOCAL TIME ZONE 'UTC';
DO $$
BEGIN
    IF current_database() <> 'dsf_business_test'
        OR current_user <> 'dsf_test_migrator'
        OR session_user <> current_user
        OR inet_server_port() IS DISTINCT FROM 5432
        OR inet_server_addr() IS NULL
        OR inet_server_addr() NOT IN ('127.0.0.1'::inet, '::1'::inet)
        OR EXISTS (
            SELECT 1
            FROM pg_roles
            WHERE rolname = current_user
                AND (
                    rolsuper
                    OR rolcreatedb
                    OR rolcreaterole
                    OR rolbypassrls
                    OR rolreplication
                )
        ) THEN
        RAISE EXCEPTION 'Wrong target';
    END IF;
END $$;
COMMIT;

-- Verify all original accounts and both contenders, plus global occupancy.
WITH fixture AS (
    SELECT o.id
    FROM organizacional.organizacao o
    JOIN core.implantacao i
        ON i.id = o.implantacao_id
    WHERE i.codigo = '__TOKEN__'
        AND o.codigo = '__TOKEN__'
), contas AS (
    SELECT
        u.login,
        u.situacao,
        u.posicao_administrativa
    FROM seguranca.usuario u
    JOIN fixture f
        ON f.id = u.organizacao_id
    WHERE u.categoria_usuario = 3
)
SELECT CASE
    WHEN (
        SELECT COUNT(*)
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    ) = 4
        AND (
            SELECT COUNT(*)
            FROM contas
        ) = 5
        AND EXISTS (
            SELECT 1
            FROM contas
            WHERE login = lower('__TOKEN__') || '-base1'
                AND situacao = 1
                AND posicao_administrativa = 1
        )
        AND EXISTS (
            SELECT 1
            FROM contas
            WHERE login = lower('__TOKEN__') || '-base2'
                AND situacao = 1
                AND posicao_administrativa = 2
        )
        AND EXISTS (
            SELECT 1
            FROM contas
            WHERE login = lower('__TOKEN__') || '-base3'
                AND situacao = 1
                AND posicao_administrativa = 3
        )
        AND EXISTS (
            SELECT 1
            FROM contas
            WHERE login = lower('__TOKEN__') || '-a'
                AND situacao = 1
                AND posicao_administrativa = 4
        )
        AND EXISTS (
            SELECT 1
            FROM contas
            WHERE login = lower('__TOKEN__') || '-b'
                AND situacao = 2
                AND posicao_administrativa IS NULL
        )
    THEN 'DSF_REACTIVATION_COUNT|4|1' ELSE 'DSF_INVALID_COUNT' END;
