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
    ) <> 24 OR EXISTS (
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
        'DSF-SEMANTIC-TEST',
        'DSF semantic test',
        1,
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO organizacional.organizacao (
        implantacao_id,
        codigo,
        nome,
        criado_em_utc
    )
    SELECT
        id,
        'DSF-SEMANTIC-TEST',
        'Test',
        '2026-01-01T00:00:00+00:00'
    FROM core.implantacao
    WHERE codigo = 'DSF-SEMANTIC-TEST';
    INSERT INTO cadastro.pessoa (
        organizacao_id,
        codigo,
        tipo_pessoa,
        nome_exibicao,
        criado_em_utc
    )
    SELECT
        id,
        'DSF-SEMANTIC-TEST',
        2,
        'Test',
        '2026-01-01T00:00:00+00:00'
    FROM organizacional.organizacao
    WHERE codigo = 'DSF-SEMANTIC-TEST';
    INSERT INTO cadastro.tipo_contato (
        codigo,
        nome,
        nativo,
        protegido,
        tipo_validacao,
        permite_verificacao,
        criado_em_utc
    )
    VALUES (
        'DSF_SEMANTIC_TEST',
        'Test',
        TRUE,
        TRUE,
        1,
        FALSE,
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO cadastro.pessoa_contato (
        pessoa_id,
        tipo_contato_id,
        valor,
        principal,
        ativo,
        criado_em_utc
    )
    SELECT
        p.id,
        t.id,
        'test',
        TRUE,
        TRUE,
        '2026-01-01T00:00:00+00:00'
    FROM cadastro.pessoa p
    CROSS JOIN cadastro.tipo_contato t
    WHERE p.codigo = 'DSF-SEMANTIC-TEST'
        AND t.codigo = 'DSF_SEMANTIC_TEST';

    BEGIN
        INSERT INTO cadastro.pessoa_contato(
            pessoa_id,
            tipo_contato_id,
            valor,
            principal,
            ativo,
            criado_em_utc
        )
        SELECT
            p.id,
            t.id,
            'test',
            TRUE,
            TRUE,
            '2026-01-01T00:00:00+00:00'
        FROM cadastro.pessoa p
        CROSS JOIN cadastro.tipo_contato t
        WHERE p.codigo = 'DSF-SEMANTIC-TEST'
            AND t.codigo = 'DSF_SEMANTIC_TEST';
        actual := 'accepted';
    EXCEPTION WHEN SQLSTATE '23505' THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    END;
    RAISE NOTICE 'DSF_RESULT|TS17|%', actual;
END $$;
ROLLBACK;
SELECT 'DSF_ROLLBACK|TS17';
