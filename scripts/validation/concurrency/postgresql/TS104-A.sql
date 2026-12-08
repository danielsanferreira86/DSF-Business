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
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM core.implantacao
        WHERE codigo = '__TOKEN__'
    ) THEN
        RAISE EXCEPTION 'Missing fixture';
    END IF;

    INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
VALUES (
    (SELECT id FROM core.modulo WHERE codigo = '__TOKEN__-A'),
    (SELECT id FROM core.modulo WHERE codigo = '__TOKEN__-B'),
    CURRENT_TIMESTAMP
);
END $$;

SELECT pg_advisory_xact_lock(hashtextextended('__TOKEN__', 0));
SELECT pg_sleep(30);
COMMIT;
SELECT 'DSF_COMMITTED';
