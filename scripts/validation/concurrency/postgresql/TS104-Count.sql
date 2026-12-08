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
SELECT CASE WHEN (SELECT COUNT(*) FROM core.modulo_dependencia d
JOIN core.modulo a ON a.id = d.modulo_id
JOIN core.modulo b ON b.id = d.modulo_requerido_id WHERE a.codigo IN ('__TOKEN__-A', '__TOKEN__-B') AND b.codigo IN ('__TOKEN__-A', '__TOKEN__-B')) = 1
    AND EXISTS (SELECT 1 FROM core.modulo_dependencia d
JOIN core.modulo a ON a.id = d.modulo_id
JOIN core.modulo b ON b.id = d.modulo_requerido_id WHERE a.codigo = '__TOKEN__-A' AND b.codigo = '__TOKEN__-B')
    THEN '1' ELSE 'DSF_INVALID_COUNT' END;
