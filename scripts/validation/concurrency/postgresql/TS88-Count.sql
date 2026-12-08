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
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    ) = 4
        AND (
            SELECT COUNT(*)
            FROM seguranca.usuario
            WHERE categoria_usuario = 3
                AND situacao = 1
                AND posicao_administrativa BETWEEN 1 AND 4
                AND organizacao_id = (
                    SELECT o.id
                    FROM organizacional.organizacao o
                    JOIN core.implantacao i
                        ON i.id = o.implantacao_id
                    WHERE i.codigo = '__TOKEN__'
                        AND o.codigo = '__TOKEN__'
                )
                AND login IN (lower('__TOKEN__') || '-base1', lower('__TOKEN__') || '-base2', lower('__TOKEN__') || '-base3',
            lower('__TOKEN__') || '-a', lower('__TOKEN__') || '-b')
        ) = 4
        AND EXISTS (
            SELECT 1
            FROM seguranca.usuario
            WHERE categoria_usuario = 3
                AND situacao = 1
                AND posicao_administrativa = 4
                AND login = lower('__TOKEN__') || '-a'
                AND organizacao_id = (
                    SELECT o.id
                    FROM organizacional.organizacao o
                    JOIN core.implantacao i
                        ON i.id = o.implantacao_id
                    WHERE i.codigo = '__TOKEN__'
                        AND o.codigo = '__TOKEN__'
                )
        )
        AND NOT EXISTS (
            SELECT 1
            FROM seguranca.usuario
            WHERE login = lower('__TOKEN__') || '-b'
        )
    THEN '4' ELSE 'DSF_INVALID_COUNT' END;
