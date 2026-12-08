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
BEGIN;
DELETE FROM core.modulo_dependencia
WHERE modulo_id IN (SELECT id FROM core.modulo WHERE codigo IN ('__TOKEN__-A', '__TOKEN__-B'))
    AND modulo_requerido_id IN (SELECT id FROM core.modulo WHERE codigo IN ('__TOKEN__-A', '__TOKEN__-B'));
DELETE FROM core.modulo WHERE codigo IN ('__TOKEN__-A', '__TOKEN__-B');
DELETE FROM core.implantacao WHERE codigo = '__TOKEN__';
COMMIT;
SELECT CASE WHEN EXISTS (SELECT 1 FROM core.modulo WHERE codigo IN ('__TOKEN__-A', '__TOKEN__-B'))
    OR EXISTS (SELECT 1 FROM core.implantacao WHERE codigo = '__TOKEN__')
    THEN 'DSF_RESIDUAL' ELSE 'DSF_CLEAN' END;
