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
    candidate text;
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
        4,
        'abcdefghijklmnopqrstuvwxyz0123456789._-',
        'Fixture de vagas administrativas',
        'fixture-inutilizavel',
        4,
        TRUE,
        criado
    )
    RETURNING id INTO STRICT usuario_a;

    FOREACH candidate IN ARRAY ARRAY['', ' ', ' a', 'a ', 'a b', 'A', chr(233), 'a@b', 'a/b', chr(9)]
    LOOP
        BEGIN
            UPDATE seguranca.usuario SET login = candidate WHERE id = usuario_a;
            RAISE EXCEPTION 'TS100: expected ck_usuario_login';
        EXCEPTION WHEN check_violation THEN
            GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
            IF actual IS DISTINCT FROM 'ck_usuario_login' THEN
                RAISE;
            END IF;
        END;
    END LOOP;
    RAISE NOTICE 'DSF_RESULT|TS100|accepted';
END $$;

ROLLBACK;
SELECT 'DSF_ROLLBACK|TS100';
