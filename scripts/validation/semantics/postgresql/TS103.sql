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
    INSERT INTO auditoria.evento (uuid, correlacao_uuid, tipo_evento_id, origem, canal_acesso, operacao, resultado, ocorrido_em_utc)
    VALUES (gen_random_uuid(), v_correlation, v_event_type, 4, 1, 'FIXTURE', 2, CURRENT_TIMESTAMP);
    BEGIN
        INSERT INTO auditoria.evento (uuid, correlacao_uuid, tipo_evento_id, origem, canal_acesso, operacao, resultado, ocorrido_em_utc)
        VALUES (gen_random_uuid(), gen_random_uuid(), v_event_type, 4, 1, 'FIXTURE', 2, CURRENT_TIMESTAMP);
        RAISE EXCEPTION 'Missing audit context accepted';
    EXCEPTION WHEN SQLSTATE 'P0201' THEN
        IF SQLERRM <> 'contexto_auditoria_invalido' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'DSF_RESULT|TS103|contexto_auditoria_invalido';
END $$;
ROLLBACK;
SELECT 'DSF_ROLLBACK|TS103';
