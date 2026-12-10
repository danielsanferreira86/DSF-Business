BEGIN;
SET LOCAL TIME ZONE 'UTC';
DO $$
DECLARE
    actual text;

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
    ) <> 25 OR EXISTS (
        SELECT 1
        FROM core.implantacao
    ) THEN
        RAISE EXCEPTION 'Unexpected TEST baseline';
    END IF;

    BEGIN
        INSERT INTO core.historico_script(
            uuid,
            codigo_script,
            categoria,
            provedor,
            descricao,
            checksum,
            versao_aplicacao,
            iniciado_em_utc,
            finalizado_em_utc,
            duracao_ms,
            resultado,
            correlacao_uuid
        )
        VALUES (
            gen_random_uuid(),
            'SE99999',
            2,
            'postgresql',
            'DSF semantic test',
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
            'test',
            '2026-01-01T01:00:00+01:00',
            '2026-01-01T01:00:00+01:00',
            0,
            2,
            gen_random_uuid()
        );
        IF NOT EXISTS (
            SELECT 1
            FROM core.historico_script
            WHERE codigo_script = 'SE99999'
                AND iniciado_em_utc = '2026-01-01T00:00:00+00:00'::timestamptz
                AND extract(timezone
                FROM iniciado_em_utc) = 0
        ) THEN
            RAISE EXCEPTION 'UTC verification failed';
        END IF;
        actual := 'accepted';
    END;
    RAISE NOTICE 'DSF_RESULT|TS09|%', actual;
END $$;
ROLLBACK;
SELECT 'DSF_ROLLBACK|TS09';
