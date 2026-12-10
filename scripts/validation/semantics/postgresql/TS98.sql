BEGIN;
SET LOCAL TIME ZONE 'UTC';

DO $$
DECLARE
    criado timestamptz := '2026-01-01T00:00:00+00:00';
    prefixo text := 'dsf_' || replace(gen_random_uuid()::text, '-', '');
    implantacao bigint;
    org_id bigint;
    usuario_a bigint;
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

    IF EXISTS (
        SELECT 1
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    ) THEN
        RAISE EXCEPTION 'Administrative positions must be free before this test';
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
        'Fixture de vagas administrativas',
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
    VALUES (implantacao, prefixo, 'Fixture de vagas administrativas', criado)
    RETURNING id INTO STRICT org_id;

    INSERT INTO seguranca.usuario (
        organizacao_id,
        categoria_usuario,
        posicao_administrativa,
        login,
        nome_exibicao,
        senha_hash,
        situacao,
        exigir_troca_senha,
        criado_em_utc
    )
    VALUES (
        org_id,
        3,
        1,
        CONCAT(prefixo, '-base1'),
        'Fixture de vagas administrativas',
        'fixture-inutilizavel',
        1,
        TRUE,
        criado
    );

    INSERT INTO seguranca.usuario (
        organizacao_id,
        categoria_usuario,
        posicao_administrativa,
        login,
        nome_exibicao,
        senha_hash,
        situacao,
        exigir_troca_senha,
        criado_em_utc
    )
    VALUES (
        org_id,
        3,
        2,
        CONCAT(prefixo, '-base2'),
        'Fixture de vagas administrativas',
        'fixture-inutilizavel',
        1,
        TRUE,
        criado
    );

    INSERT INTO seguranca.usuario (
        organizacao_id,
        categoria_usuario,
        posicao_administrativa,
        login,
        nome_exibicao,
        senha_hash,
        situacao,
        exigir_troca_senha,
        criado_em_utc
    )
    VALUES (
        org_id,
        3,
        3,
        CONCAT(prefixo, '-base3'),
        'Fixture de vagas administrativas',
        'fixture-inutilizavel',
        1,
        TRUE,
        criado
    );

    INSERT INTO seguranca.usuario (
        organizacao_id,
        categoria_usuario,
        posicao_administrativa,
        login,
        nome_exibicao,
        senha_hash,
        situacao,
        exigir_troca_senha,
        criado_em_utc
    )
    VALUES (
        org_id,
        3,
        NULL,
        CONCAT(prefixo, '-a'),
        'Fixture de vagas administrativas',
        'fixture-inutilizavel',
        2,
        TRUE,
        criado
    )
    RETURNING id INTO STRICT usuario_a;

    IF (
        SELECT COUNT(*)
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    ) <> 3 THEN
        RAISE EXCEPTION 'Expected 3 occupied contractor positions';
    END IF;

    BEGIN
        UPDATE seguranca.usuario
        SET situacao = 1
        WHERE id = usuario_a
            AND organizacao_id = org_id
            AND categoria_usuario = 3;
        RAISE EXCEPTION 'TS98: expected ck_usuario_posicao_admin';
    EXCEPTION WHEN SQLSTATE '23514' THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'ck_usuario_posicao_admin' THEN
            RAISE;
        END IF;
    END;

    IF NOT EXISTS (
        SELECT 1
        FROM seguranca.usuario
        WHERE id = usuario_a
            AND organizacao_id = org_id
            AND categoria_usuario = 3
            AND situacao = 2
            AND posicao_administrativa IS NULL
    ) THEN
        RAISE EXCEPTION 'Unexpected fixture state or administrative position';
    END IF;

    UPDATE seguranca.usuario
    SET situacao = 1,
        posicao_administrativa = 4
    WHERE id = usuario_a
        AND organizacao_id = org_id
        AND categoria_usuario = 3;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Fixture UPDATE missed its row';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM seguranca.usuario
        WHERE id = usuario_a
            AND organizacao_id = org_id
            AND categoria_usuario = 3
            AND situacao = 1
            AND posicao_administrativa = 4
    ) THEN
        RAISE EXCEPTION 'Unexpected fixture state or administrative position';
    END IF;

    IF (
        SELECT COUNT(*)
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    ) <> 4 THEN
        RAISE EXCEPTION 'Expected 4 occupied contractor positions';
    END IF;
    RAISE NOTICE 'DSF_RESULT|TS98|accepted';
END $$;

ROLLBACK;
SELECT 'DSF_ROLLBACK|TS98';
