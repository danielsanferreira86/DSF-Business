BEGIN;
SET LOCAL TIME ZONE 'UTC';

DO $$
DECLARE
    nodes bigint[];
    root_id bigint;
    plan_line text;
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
    IF (
        SELECT count(*)
        FROM core.historico_script
        WHERE categoria = 1 AND resultado = 2
    ) <> 24 OR EXISTS (
        SELECT 1
        FROM core.implantacao
    ) THEN
        RAISE EXCEPTION 'Unexpected TEST baseline';
    END IF;

    WITH inserted AS (
        INSERT INTO core.modulo (codigo, nome, descricao, nativo, obrigatorio, permite_web, permite_mobile, ativo, criado_em_utc)
        SELECT gen_random_uuid()::text, 'Fixture', 'Fixture', false, false, true, false, true, CURRENT_TIMESTAMP
        FROM generate_series(1, 257)
        RETURNING id
    )
    SELECT array_agg(id ORDER BY id) INTO nodes FROM inserted;
    root_id := nodes[1];
    INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
    SELECT id, root_id, CURRENT_TIMESTAMP FROM unnest(nodes) AS n(id) WHERE id <> root_id;
    FOR plan_line IN EXPLAIN (ANALYZE, BUFFERS)
        SELECT count(*) FROM core.modulo_dependencia WHERE modulo_requerido_id = root_id
    LOOP
        RAISE NOTICE '%', plan_line;
    END LOOP;
    IF (SELECT count(*) FROM core.modulo_dependencia WHERE modulo_requerido_id = root_id) <> 256 THEN
        RAISE EXCEPTION 'Unexpected reverse dependency count';
    END IF;
    RAISE NOTICE 'DSF_RESULT|TS107|accepted';
END $$;
ROLLBACK;
SELECT 'DSF_ROLLBACK|TS107';
