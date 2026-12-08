BEGIN;
SET LOCAL TIME ZONE 'UTC';

DO $$
DECLARE
    actual text;
    v_module bigint;
    v_category bigint;
    v_definition bigint;
    v_installation bigint;
    v_organization bigint;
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
    ) <> 22 OR EXISTS (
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

    INSERT INTO core.parametro_categoria (
        codigo,
        nome,
        criado_em_utc
    )
    VALUES (
        gen_random_uuid()::text,
        'Fixture',
        CURRENT_TIMESTAMP
    )
    RETURNING id INTO STRICT v_category;

    INSERT INTO core.parametro_definicao (
        modulo_id,
        categoria_id,
        codigo,
        nome,
        tipo_dado,
        obrigatorio,
        sensivel,
        editavel,
        exige_reinicio,
        exige_justificativa,
        criado_em_utc
    )
    VALUES (
        v_module,
        v_category,
        gen_random_uuid()::text,
        'Fixture',
        4,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        CURRENT_TIMESTAMP
    )
    RETURNING id INTO STRICT v_definition;

    INSERT INTO core.implantacao (
        uuid,
        codigo,
        descricao,
        situacao,
        criado_em_utc
    )
    VALUES (
        gen_random_uuid(),
        gen_random_uuid()::text,
        'Fixture',
        1,
        CURRENT_TIMESTAMP
    )
    RETURNING id INTO STRICT v_installation;

    INSERT INTO organizacional.organizacao (
        implantacao_id,
        codigo,
        nome,
        criado_em_utc
    )
    VALUES (
        v_installation,
        gen_random_uuid()::text,
        'Fixture',
        CURRENT_TIMESTAMP
    )
    RETURNING id INTO STRICT v_organization;

    INSERT INTO core.parametro_escopo (
        parametro_definicao_id,
        tipo_escopo,
        criado_em_utc
    )
    VALUES (
        v_definition,
        1,
        CURRENT_TIMESTAMP
    );

    INSERT INTO core.parametro_valor (
        parametro_definicao_id,
        tipo_escopo,
        implantacao_id,
        organizacao_id,
        valor,
        criado_em_utc
    )
    VALUES (
        v_definition,
        1,
        v_installation,
        NULL,
        'custom',
        CURRENT_TIMESTAMP
    );

    BEGIN
        INSERT INTO core.parametro_valor (
            parametro_definicao_id,
            tipo_escopo,
            implantacao_id,
            organizacao_id,
            valor,
            criado_em_utc
        )
        VALUES (
            v_definition,
            1,
            v_installation,
            NULL,
            'custom',
            CURRENT_TIMESTAMP
        );
        RAISE EXCEPTION 'Unexpected acceptance';
    EXCEPTION WHEN SQLSTATE '23505' THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'ux_parametro_valor_implantacao' THEN
            RAISE;
        END IF;
    END;

    BEGIN
        UPDATE core.parametro_valor
        SET organizacao_id = v_organization
        WHERE parametro_definicao_id = v_definition
            AND tipo_escopo = 1;
        RAISE EXCEPTION 'Unexpected acceptance';
    EXCEPTION WHEN SQLSTATE '23514' THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'ck_parametro_valor_contexto' THEN
            RAISE;
        END IF;
    END;

    BEGIN
        INSERT INTO core.parametro_valor (
            parametro_definicao_id,
            tipo_escopo,
            implantacao_id,
            organizacao_id,
            valor,
            criado_em_utc
        )
        VALUES (
            v_definition,
            2,
            v_installation,
            v_organization,
            'custom',
            CURRENT_TIMESTAMP
        );
        RAISE EXCEPTION 'Unexpected acceptance';
    EXCEPTION WHEN SQLSTATE '23503' THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'fk_parametro_valor_escopo' THEN
            RAISE;
        END IF;
    END;
    RAISE NOTICE 'DSF_RESULT|TS101|accepted';
END $$;
ROLLBACK;
SELECT 'DSF_ROLLBACK|TS101';
