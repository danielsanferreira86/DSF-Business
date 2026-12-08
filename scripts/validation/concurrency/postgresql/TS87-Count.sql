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

-- Check global occupancy, exact fixture ownership, and which contender committed.
SELECT CASE
    WHEN (
        SELECT COUNT(*)
        FROM seguranca.usuario
        WHERE categoria_usuario = 1
            AND posicao_administrativa IS NOT NULL
    ) = 1
        AND (
            SELECT COUNT(*)
            FROM seguranca.usuario
            WHERE categoria_usuario = 1
                AND situacao = 1
                AND posicao_administrativa BETWEEN 1 AND 1
                AND organizacao_id IS NULL
                AND login IN (lower('__TOKEN__') || '-a', lower('__TOKEN__') || '-b')
        ) = 1
        AND EXISTS (
            SELECT 1
            FROM seguranca.usuario
            WHERE categoria_usuario = 1
                AND situacao = 1
                AND posicao_administrativa = 1
                AND login = lower('__TOKEN__') || '-a'
                AND organizacao_id IS NULL
        )
        AND NOT EXISTS (
            SELECT 1
            FROM seguranca.usuario
            WHERE login = lower('__TOKEN__') || '-b'
        )
    THEN '1' ELSE 'DSF_INVALID_COUNT' END;
