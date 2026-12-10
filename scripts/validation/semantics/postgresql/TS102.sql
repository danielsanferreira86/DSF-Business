BEGIN;
SET LOCAL TIME ZONE 'UTC';

DO $$
DECLARE
    actual text;
    v_a bigint;
    v_b bigint;
    v_c bigint;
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
    RETURNING id INTO STRICT v_a;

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
    RETURNING id INTO STRICT v_b;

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
    RETURNING id INTO STRICT v_c;

    INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
    VALUES (v_a, v_b, CURRENT_TIMESTAMP);
    INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
    VALUES (v_b, v_c, CURRENT_TIMESTAMP);
    BEGIN
        INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
        VALUES (v_c, v_a, CURRENT_TIMESTAMP);
        RAISE EXCEPTION 'Cycle accepted';
    EXCEPTION WHEN SQLSTATE 'P0191' THEN
        IF SQLERRM <> 'ciclo_modulo_dependencia' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'DSF_RESULT|TS102|ciclo_modulo_dependencia';
END $$;
ROLLBACK;
SELECT 'DSF_ROLLBACK|TS102';
