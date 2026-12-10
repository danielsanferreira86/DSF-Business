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
    INSERT INTO cadastro.pais (
        nome,
        iso2,
        iso3,
        origem_dados,
        situacao_validacao,
        criado_em_utc
    )
    VALUES (
        'Brazil',
        'BR',
        'BRA',
        1,
        1,
        '2026-01-01T00:00:00+00:00'
    ), (
        'Other',
        'ZZ',
        'ZZZ',
        1,
        1,
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO cadastro.estado (
        pais_id,
        nome,
        origem_dados,
        situacao_validacao,
        criado_em_utc
    )
    SELECT
        id,
        'Test',
        1,
        1,
        '2026-01-01T00:00:00+00:00'
    FROM cadastro.pais
    WHERE iso2 = 'BR';
    INSERT INTO cadastro.estado (
        pais_id,
        nome,
        origem_dados,
        situacao_validacao,
        criado_em_utc
    )
    SELECT
        id,
        'Second',
        1,
        1,
        '2026-01-01T00:00:00+00:00'
    FROM cadastro.pais
    WHERE iso2 = 'BR';
    INSERT INTO cadastro.estado (
        pais_id,
        nome,
        origem_dados,
        situacao_validacao,
        criado_em_utc
    )
    SELECT
        id,
        'Foreign',
        1,
        1,
        '2026-01-01T00:00:00+00:00'
    FROM cadastro.pais
    WHERE iso2 = 'ZZ';
    INSERT INTO cadastro.cidade (
        pais_id,
        pais_iso2,
        estado_id,
        nome,
        origem_dados,
        situacao_validacao,
        criado_em_utc,
        estado_chave
    )
    SELECT
        id,
        iso2,
        (
            SELECT id
            FROM cadastro.estado
            WHERE pais_id = p.id
                AND nome = 'Test'
        ),
        'Test',
        1,
        1,
        '2026-01-01T00:00:00+00:00',
        COALESCE ((
            SELECT id
            FROM cadastro.estado
            WHERE pais_id = p.id
                AND nome = 'Test'
        ), CAST(0 AS BIGINT))
    FROM cadastro.pais p
    WHERE iso2 = 'BR';
    INSERT INTO cadastro.cidade (
        pais_id,
        pais_iso2,
        estado_id,
        nome,
        origem_dados,
        situacao_validacao,
        criado_em_utc,
        estado_chave
    )
    SELECT
        id,
        iso2,
        (
            SELECT id
            FROM cadastro.estado
            WHERE pais_id = p.id
                AND nome = 'Test'
        ),
        'SecondCity',
        1,
        1,
        '2026-01-01T00:00:00+00:00',
        COALESCE ((
            SELECT id
            FROM cadastro.estado
            WHERE pais_id = p.id
                AND nome = 'Test'
        ), CAST(0 AS BIGINT))
    FROM cadastro.pais p
    WHERE iso2 = 'BR';

    BEGIN
        UPDATE cadastro.cidade
        SET estado_id = NULL,
            estado_chave = 0
        WHERE nome = 'Test';
        actual := 'accepted';
    EXCEPTION WHEN SQLSTATE '23514' THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    END;
    RAISE NOTICE 'DSF_RESULT|TS46|%', actual;
END $$;
ROLLBACK;
SELECT 'DSF_ROLLBACK|TS46';
