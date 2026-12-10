BEGIN;
SET LOCAL TIME ZONE 'UTC';

DO $$
DECLARE
    criado timestamptz := '2026-01-01T00:00:00+00:00';
    prefixo text := 'dsf_' || replace(gen_random_uuid()::text, '-', '');
    implantacao bigint;
    org_a bigint;
    org_b bigint;
    pessoa bigint;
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

    INSERT INTO cadastro.pessoa (
        organizacao_id,
        codigo,
        tipo_pessoa,
        nome_exibicao,
        criado_em_utc
    )
    VALUES (
        org_a,
        prefixo,
        1,
        'Fixture de seguranca',
        criado
    )
    RETURNING id INTO STRICT pessoa;

    INSERT INTO cadastro.pessoa_fisica (pessoa_id, organizacao_id, nome_completo)
    VALUES (pessoa, org_a, 'Fixture de seguranca');

    BEGIN
        INSERT INTO seguranca.usuario (
            organizacao_id,
            pessoa_id,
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
            org_b,
            pessoa,
            4,
            NULL,
            CONCAT(prefixo, '-a'),
            'Fixture de seguranca',
            'fixture-inutilizavel',
            1,
            TRUE,
            criado
        );
        RAISE EXCEPTION 'TS79: expected fk_usuario_pessoa_fisica';
    EXCEPTION WHEN SQLSTATE '23503' THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'fk_usuario_pessoa_fisica' THEN
            RAISE;
        END IF;
    END;
    RAISE NOTICE 'DSF_RESULT|TS79|fk_usuario_pessoa_fisica';
END $$;

ROLLBACK;
SELECT 'DSF_ROLLBACK|TS79';
