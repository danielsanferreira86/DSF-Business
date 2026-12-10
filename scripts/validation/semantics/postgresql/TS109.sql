BEGIN;
SET LOCAL TIME ZONE 'UTC';

DO $$
DECLARE
    actual text;
    v_module bigint;
    v_event_type bigint;
    v_correlation uuid := gen_random_uuid();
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

    INSERT INTO core.modulo (
        codigo,
        nome,
        descricao,
        nativo,
        obrigatorio,
        permite_web,
        permite_mobile,
        ativo,
        criado_em_utc
    )
    VALUES (
        gen_random_uuid()::text,
        'Fixture',
        'Fixture',
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        TRUE,
        CURRENT_TIMESTAMP
    )
    RETURNING id INTO STRICT v_module;

    INSERT INTO auditoria.tipo_evento (modulo_id, codigo, nome, descricao, nivel_minimo, criticidade, obrigatorio, ativo, criado_em_utc)
    VALUES (v_module, 'DSF_FIXTURE', 'Fixture', 'Fixture', 3, 1, true, true, CURRENT_TIMESTAMP)
    RETURNING id INTO STRICT v_event_type;

    INSERT INTO auditoria.contexto_transacao (correlacao_uuid)
    VALUES (v_correlation);
    FOR v_origin IN 0..9 LOOP
        BEGIN
            INSERT INTO auditoria.evento
                (uuid, correlacao_uuid, tipo_evento_id, origem, canal_acesso, operacao, resultado, ocorrido_em_utc)
            VALUES (gen_random_uuid(), v_correlation, v_event_type, v_origin, 1, 'FIXTURE', 1, CURRENT_TIMESTAMP);
            IF v_origin NOT BETWEEN 1 AND 8 THEN RAISE EXCEPTION 'Invalid origin accepted'; END IF;
        EXCEPTION WHEN check_violation THEN
            GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
            IF v_origin BETWEEN 1 AND 8 OR actual IS DISTINCT FROM 'ck_evento_1' THEN RAISE; END IF;
        END;
    END LOOP;
    IF (SELECT count(DISTINCT origem) FROM auditoria.evento WHERE correlacao_uuid = v_correlation) <> 8 THEN
        RAISE EXCEPTION 'Origin readback mismatch';
    END IF;
    PERFORM set_config('dsf.probe_correlation', v_correlation::text, false);
    RAISE NOTICE 'DSF_RESULT|TS109|origens_verificadas';
END $$;
SELECT current_setting('dsf.probe_correlation') AS probe_id \gset
ROLLBACK;
SELECT NOT EXISTS (SELECT 1 FROM auditoria.evento WHERE correlacao_uuid = :'probe_id'::uuid) AS clean \gset
\if :clean
SELECT 'DSF_ROLLBACK|TS109';
\else
DO $$ BEGIN RAISE EXCEPTION 'Rollback residue'; END $$;
\endif
