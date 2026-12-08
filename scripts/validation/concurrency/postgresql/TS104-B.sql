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
DECLARE
    actual text;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM core.implantacao
        WHERE codigo = '__TOKEN__'
    ) THEN
        RAISE EXCEPTION 'Missing fixture';
    END IF;

    -- Require a server-side lock timeout on the competing INSERT before retrying.
    PERFORM set_config('lock_timeout', '5s', TRUE);
    BEGIN
        UPDATE core.capacidade SET ativo = ativo WHERE codigo = 'MULTIORGANIZACAO';
        RAISE EXCEPTION 'Expected capability update to wait on module validation';
    EXCEPTION WHEN SQLSTATE '55P03' THEN
        NULL;
    END;
    BEGIN
        UPDATE core.parametro_definicao SET valor_padrao = valor_padrao WHERE codigo = 'DSF_PRECISAO_QUANTIDADE';
        RAISE EXCEPTION 'Expected parameter validation to wait on the catalog fence';
    EXCEPTION WHEN SQLSTATE '55P03' THEN
        NULL;
    END;
    BEGIN
        INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
VALUES (
    (SELECT id FROM core.modulo WHERE codigo = '__TOKEN__-B'),
    (SELECT id FROM core.modulo WHERE codigo = '__TOKEN__-A'),
    CURRENT_TIMESTAMP
);
        RAISE EXCEPTION 'Expected the competing INSERT to wait';
    EXCEPTION WHEN SQLSTATE '55P03' THEN
        NULL;
    END;

    PERFORM set_config('lock_timeout', '40s', TRUE);
    BEGIN
        INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
VALUES (
    (SELECT id FROM core.modulo WHERE codigo = '__TOKEN__-B'),
    (SELECT id FROM core.modulo WHERE codigo = '__TOKEN__-A'),
    CURRENT_TIMESTAMP
);
        RAISE EXCEPTION 'Expected unique index ciclo_modulo_dependencia';
    EXCEPTION WHEN SQLSTATE 'P0191' THEN
        IF SQLERRM <> 'ciclo_modulo_dependencia' THEN
            RAISE;
        END IF;
    END;
END $$;
ROLLBACK;
SELECT 'DSF_INSERT_WAIT_OBSERVED';
SELECT 'DSF_EXPECTED_REJECTION|P0191|ciclo_modulo_dependencia';
