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
DELETE
FROM seguranca.usuario
WHERE login IN (lower('__TOKEN__') || '-base1', lower('__TOKEN__') || '-base2', lower('__TOKEN__') || '-base3', lower('__TOKEN__') || '-a',
    lower('__TOKEN__') || '-b')
    AND categoria_usuario = 3
    AND organizacao_id = (
        SELECT o.id
        FROM organizacional.organizacao o
        JOIN core.implantacao i
            ON i.id = o.implantacao_id
        WHERE i.codigo = '__TOKEN__'
            AND o.codigo = '__TOKEN__'
    );
DELETE FROM organizacional.organizacao
WHERE id = (
    SELECT o.id
    FROM organizacional.organizacao o
    JOIN core.implantacao i
        ON i.id = o.implantacao_id
    WHERE i.codigo = '__TOKEN__'
        AND o.codigo = '__TOKEN__'
);
DELETE FROM core.implantacao
WHERE codigo = '__TOKEN__';

COMMIT;

SELECT CASE WHEN EXISTS (
    SELECT 1
    FROM seguranca.usuario
    WHERE login IN (lower('__TOKEN__') || '-base1', lower('__TOKEN__') || '-base2',
            lower('__TOKEN__') || '-base3', lower('__TOKEN__') || '-a', lower('__TOKEN__') || '-b')
)
        OR EXISTS (
            SELECT 1
            FROM core.implantacao
            WHERE codigo = '__TOKEN__'
        )
        OR EXISTS (
            SELECT 1
            FROM organizacional.organizacao
            WHERE codigo = '__TOKEN__'
        )
    THEN 'DSF_RESIDUAL' ELSE 'DSF_CLEAN' END;
