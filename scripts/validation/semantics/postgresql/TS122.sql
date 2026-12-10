BEGIN;
SET LOCAL TIME ZONE 'UTC';

DO $$
DECLARE
    criado timestamptz := '2026-01-01T00:00:00+00:00';
    prefixo text := 'dsf_' || replace(gen_random_uuid()::text, '-', '');
    implantacao bigint;
    org_a bigint;
    org_b bigint;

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

    INSERT INTO core.implantacao (
        uuid,
        codigo,
        descricao,
        situacao,
        criado_em_utc
    )
    VALUES (
        gen_random_uuid(),
        prefixo,
        'Fixture de seguranca',
        1,
        criado
    )
    RETURNING id INTO STRICT implantacao;

    INSERT INTO organizacional.organizacao (
        implantacao_id,
        codigo,
        nome,
        criado_em_utc
    )
    VALUES (implantacao, CONCAT(prefixo, '-a'), 'Fixture de seguranca', criado)
    RETURNING id INTO STRICT org_a;
    INSERT INTO organizacional.organizacao (
        implantacao_id,
        codigo,
        nome,
        criado_em_utc
    )
    VALUES (implantacao, CONCAT(prefixo, '-b'), 'Fixture de seguranca', criado)
    RETURNING id INTO STRICT org_b;

    INSERT INTO cadastro.tipo_endereco (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc)
    VALUES (NULL, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado),
        (org_a, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado),
        (org_b, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado);
    BEGIN
        INSERT INTO cadastro.tipo_endereco (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc)
        VALUES (org_a, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado);
        RAISE EXCEPTION 'Duplicate accepted';
    EXCEPTION WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'ux_tipo_endereco_codigo_org' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'ESCOPO|tipo_endereco|ok';

    INSERT INTO cadastro.tipo_contato (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc, tipo_validacao, permite_verificacao)
    VALUES (NULL, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, 1, false),
        (org_a, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, 1, false),
        (org_b, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, 1, false);
    BEGIN
        INSERT INTO cadastro.tipo_contato (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc, tipo_validacao, permite_verificacao)
        VALUES (org_a, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, 1, false);
        RAISE EXCEPTION 'Duplicate accepted';
    EXCEPTION WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'ux_tipo_contato_codigo_org' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'ESCOPO|tipo_contato|ok';

    INSERT INTO cadastro.tipo_documento (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc, permite_pessoa_fisica, permite_pessoa_juridica, exige_pais_emissor, exige_estado_emissor, exige_orgao_emissor, exige_data_emissao, exige_data_validade, estrategia_validacao, estrategia_unicidade)
    VALUES (NULL, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, true, true, false, false, false, false, false, 'TEST', 1),
        (org_a, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, true, true, false, false, false, false, false, 'TEST', 1),
        (org_b, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, true, true, false, false, false, false, false, 'TEST', 1);
    BEGIN
        INSERT INTO cadastro.tipo_documento (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc, permite_pessoa_fisica, permite_pessoa_juridica, exige_pais_emissor, exige_estado_emissor, exige_orgao_emissor, exige_data_emissao, exige_data_validade, estrategia_validacao, estrategia_unicidade)
        VALUES (org_a, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, true, true, false, false, false, false, false, 'TEST', 1);
        RAISE EXCEPTION 'Duplicate accepted';
    EXCEPTION WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'ux_tipo_documento_codigo_org' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'ESCOPO|tipo_documento|ok';

    INSERT INTO cadastro.tipo_relacionamento (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc, tipo_pessoa_origem, tipo_pessoa_destino, simetrico)
    VALUES (NULL, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, 1, 1, false),
        (org_a, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, 1, 1, false),
        (org_b, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, 1, 1, false);
    BEGIN
        INSERT INTO cadastro.tipo_relacionamento (organizacao_id, uuid, codigo, nome, nativo, protegido, criado_em_utc, tipo_pessoa_origem, tipo_pessoa_destino, simetrico)
        VALUES (org_a, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, 1, 1, false);
        RAISE EXCEPTION 'Duplicate accepted';
    EXCEPTION WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'ux_tipo_relacionamento_codigo_org' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'ESCOPO|tipo_relacionamento|ok';

    INSERT INTO cadastro.unidade_medida (organizacao_id, uuid, codigo, descricao, nativo, protegido, criado_em_utc, simbolo, grandeza, permite_fracionamento, casas_decimais_maximas)
    VALUES (NULL, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, 'U', 1, false, 0),
        (org_a, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, 'U', 1, false, 0),
        (org_b, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, 'U', 1, false, 0);
    BEGIN
        INSERT INTO cadastro.unidade_medida (organizacao_id, uuid, codigo, descricao, nativo, protegido, criado_em_utc, simbolo, grandeza, permite_fracionamento, casas_decimais_maximas)
        VALUES (org_a, gen_random_uuid(), 'F_SCOPE', 'Fixture', false, false, criado, 'U', 1, false, 0);
        RAISE EXCEPTION 'Duplicate accepted';
    EXCEPTION WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'ux_unidade_medida_codigo_org' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'ESCOPO|unidade_medida|ok';
END $$;
ROLLBACK;
SELECT 'DSF_RESULT|TS122|escopos_verificados';
SELECT 'DSF_ROLLBACK|TS122';
