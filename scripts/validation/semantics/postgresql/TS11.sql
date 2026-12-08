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
    ) <> 22 OR EXISTS (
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
    INSERT INTO cadastro.pessoa_juridica (pessoa_id, organizacao_id, razao_social)
    SELECT
        id,
        organizacao_id,
        'Test'
    FROM cadastro.pessoa
    WHERE codigo = 'DSF-SEMANTIC-TEST';
    INSERT INTO organizacional.empresa (
        organizacao_id,
        pessoa_id,
        codigo,
        nome_exibicao,
        criado_em_utc
    )
    SELECT
        organizacao_id,
        id,
        'DSF-SEMANTIC-TEST',
        'Test',
        '2026-01-01T00:00:00+00:00'
    FROM cadastro.pessoa
    WHERE codigo = 'DSF-SEMANTIC-TEST';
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
        'DSF-SEMANTIC-TEST',
        'Test',
        'Test',
        TRUE,
        FALSE,
        TRUE,
        FALSE,
        TRUE,
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO cadastro.papel_pessoa (
        codigo,
        nome,
        nativo,
        protegido,
        criado_em_utc,
        modulo_id,
        permite_pessoa_fisica,
        permite_pessoa_juridica
    )
    SELECT
        'DSF-SEMANTIC-TEST',
        'Test',
        TRUE,
        TRUE,
        '2026-01-01T00:00:00+00:00',
        id,
        TRUE,
        TRUE
    FROM core.modulo
    WHERE codigo = 'DSF-SEMANTIC-TEST';
    INSERT INTO cadastro.pessoa_papel (
        organizacao_id,
        pessoa_id,
        papel_pessoa_id,
        empresa_id,
        data_inicio,
        criado_em_utc
    )
    SELECT
        e.organizacao_id,
        e.pessoa_id,
        r.id,
        e.id,
        '2026-01-01',
        '2026-01-01T00:00:00+00:00'
    FROM organizacional.empresa e
    CROSS JOIN cadastro.papel_pessoa r
    WHERE e.codigo = 'DSF-SEMANTIC-TEST'
        AND r.codigo = 'DSF-SEMANTIC-TEST';
    BEGIN
        INSERT INTO cadastro.pessoa_papel(
            organizacao_id,
            pessoa_id,
            papel_pessoa_id,
            empresa_id,
            data_inicio,
            criado_em_utc
        )
        SELECT
            e.organizacao_id,
            e.pessoa_id,
            r.id,
            e.id,
            '2026-01-01',
            '2026-01-01T00:00:00+00:00'
        FROM organizacional.empresa e
        CROSS JOIN cadastro.papel_pessoa r
        WHERE e.codigo = 'DSF-SEMANTIC-TEST'
            AND r.codigo = 'DSF-SEMANTIC-TEST';

        actual := 'accepted';
    EXCEPTION WHEN SQLSTATE '23505' THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    END;
    RAISE NOTICE 'DSF_RESULT|TS11|%', actual;
END $$;
ROLLBACK;
SELECT 'DSF_ROLLBACK|TS11';
