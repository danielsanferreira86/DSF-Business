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
END $$;
DO $$
DECLARE
    actual text;
BEGIN
    INSERT INTO cadastro.pessoa_documento (
        pessoa_id,
        organizacao_id,
        tipo_documento_id,
        estrategia_unicidade,
        numero,
        pais_emissor_id,
        ativo,
        criado_em_utc,
        estado_emissor_chave
    )
    SELECT
        p.id,
        p.organizacao_id,
        t.id,
        2,
        '123',
        NULL,
        TRUE,
        '2026-01-01T00:00:00+00:00',
        COALESCE (NULL, CAST(0 AS BIGINT))
    FROM cadastro.pessoa p
    CROSS JOIN cadastro.tipo_documento t
    WHERE p.codigo = '__TOKEN__'
        AND t.codigo = '__TOKEN__';
    RAISE EXCEPTION 'DSF_UNEXPECTED_ACCEPT';
EXCEPTION WHEN unique_violation THEN
    GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    IF actual IS DISTINCT FROM 'ux_documento_estrategia_2' THEN
        RAISE;
    END IF;
END $$;
ROLLBACK;
SELECT 'DSF_EXPECTED_REJECTION|23505|ux_documento_estrategia_2';
