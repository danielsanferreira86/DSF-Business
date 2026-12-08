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
SELECT COUNT(*)
FROM cadastro.pessoa_documento
WHERE pessoa_id IN (
    SELECT id
    FROM cadastro.pessoa
    WHERE codigo = '__TOKEN__'
        AND organizacao_id IN (
            SELECT id
            FROM organizacional.organizacao
            WHERE codigo = '__TOKEN__'
                AND implantacao_id IN (
                    SELECT id
                    FROM core.implantacao
                    WHERE codigo = '__TOKEN__'
                )
        )
);
