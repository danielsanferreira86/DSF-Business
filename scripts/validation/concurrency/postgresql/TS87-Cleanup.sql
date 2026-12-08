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
DELETE FROM seguranca.usuario
WHERE login IN (lower('__TOKEN__') || '-a', lower('__TOKEN__') || '-b')
    AND categoria_usuario = 1
    AND organizacao_id IS NULL;
DELETE FROM core.implantacao
WHERE codigo = '__TOKEN__';

SELECT CASE WHEN EXISTS (
    SELECT 1
    FROM seguranca.usuario
    WHERE login IN (lower('__TOKEN__') || '-a', lower('__TOKEN__') || '-b')
)
        OR EXISTS (
            SELECT 1
            FROM core.implantacao
            WHERE codigo = '__TOKEN__'
        )
    THEN 'DSF_RESIDUAL' ELSE 'DSF_CLEAN' END;
COMMIT;
