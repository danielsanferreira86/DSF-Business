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
    INSERT INTO organizacional.organizacao (
        implantacao_id,
        codigo,
        nome,
        criado_em_utc
    )
    SELECT
        id,
        'DSF-ORG-B',
        'B',
        '2026-01-01T00:00:00+00:00'
    FROM core.implantacao;
    INSERT INTO cadastro.pessoa (
        organizacao_id,
        codigo,
        tipo_pessoa,
        nome_exibicao,
        criado_em_utc
    )
    VALUES (
        (
            SELECT id
            FROM organizacional.organizacao
            WHERE codigo = 'DSF-SEMANTIC-TEST'
        ),
        'PJ1',
        2,
        'PJ1',
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO cadastro.pessoa_juridica (pessoa_id, organizacao_id, razao_social)
    VALUES ((
        SELECT id
        FROM cadastro.pessoa
        WHERE codigo = 'PJ1'
    ), (
        SELECT id
        FROM organizacional.organizacao
        WHERE codigo = 'DSF-SEMANTIC-TEST'
    ), 'PJ1');
    INSERT INTO cadastro.pessoa (
        organizacao_id,
        codigo,
        tipo_pessoa,
        nome_exibicao,
        criado_em_utc
    )
    VALUES (
        (
            SELECT id
            FROM organizacional.organizacao
            WHERE codigo = 'DSF-SEMANTIC-TEST'
        ),
        'PJ2',
        2,
        'PJ2',
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO cadastro.pessoa_juridica (pessoa_id, organizacao_id, razao_social)
    VALUES ((
        SELECT id
        FROM cadastro.pessoa
        WHERE codigo = 'PJ2'
    ), (
        SELECT id
        FROM organizacional.organizacao
        WHERE codigo = 'DSF-SEMANTIC-TEST'
    ), 'PJ2');
    INSERT INTO cadastro.pessoa (
        organizacao_id,
        codigo,
        tipo_pessoa,
        nome_exibicao,
        criado_em_utc
    )
    VALUES (
        (
            SELECT id
            FROM organizacional.organizacao
            WHERE codigo = 'DSF-SEMANTIC-TEST'
        ),
        'PJ3',
        2,
        'PJ3',
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO cadastro.pessoa_juridica (pessoa_id, organizacao_id, razao_social)
    VALUES ((
        SELECT id
        FROM cadastro.pessoa
        WHERE codigo = 'PJ3'
    ), (
        SELECT id
        FROM organizacional.organizacao
        WHERE codigo = 'DSF-SEMANTIC-TEST'
    ), 'PJ3');
    INSERT INTO cadastro.pessoa (
        organizacao_id,
        codigo,
        tipo_pessoa,
        nome_exibicao,
        criado_em_utc
    )
    VALUES (
        (
            SELECT id
            FROM organizacional.organizacao
            WHERE codigo = 'DSF-ORG-B'
        ),
        'PJB',
        2,
        'PJB',
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO cadastro.pessoa_juridica (pessoa_id, organizacao_id, razao_social)
    VALUES ((
        SELECT id
        FROM cadastro.pessoa
        WHERE codigo = 'PJB'
    ), (
        SELECT id
        FROM organizacional.organizacao
        WHERE codigo = 'DSF-ORG-B'
    ), 'PJB');
    INSERT INTO cadastro.pessoa (
        organizacao_id,
        codigo,
        tipo_pessoa,
        nome_exibicao,
        criado_em_utc
    )
    VALUES (
        (
            SELECT id
            FROM organizacional.organizacao
            WHERE codigo = 'DSF-SEMANTIC-TEST'
        ),
        'PF1',
        1,
        'PF1',
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO organizacional.empresa (
        organizacao_id,
        pessoa_id,
        codigo,
        nome_exibicao,
        criado_em_utc
    )
    VALUES (
        (
            SELECT id
            FROM organizacional.organizacao
            WHERE codigo = 'DSF-SEMANTIC-TEST'
        ),
        (
            SELECT id
            FROM cadastro.pessoa
            WHERE codigo = 'PJ1'
        ),
        'EA',
        'EA',
        '2026-01-01T00:00:00+00:00'
    );
END $$;

INSERT INTO core.parametro_valor (parametro_definicao_id, tipo_escopo, implantacao_id, organizacao_id, empresa_id, valor, criado_em_utc)
SELECT d.id, 3, o.implantacao_id, o.id, e.id, '3', CURRENT_TIMESTAMP
FROM core.parametro_definicao d
CROSS JOIN organizacional.empresa e
JOIN organizacional.organizacao o ON o.id = e.organizacao_id
WHERE d.codigo = 'DSF_PRECISAO_QUANTIDADE' AND e.codigo = 'EA' AND o.codigo = 'DSF-SEMANTIC-TEST';

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM core.parametro_valor v
        JOIN core.parametro_definicao d ON d.id = v.parametro_definicao_id
        JOIN organizacional.empresa e ON e.id = v.empresa_id
        WHERE e.codigo = 'EA' AND d.codigo = 'DSF_PRECISAO_QUANTIDADE' AND v.valor = '3' AND v.versao = 1
    ) THEN RAISE EXCEPTION 'Explicit value was not preserved'; END IF;
END $$;

\ir ../../../../database/postgresql/seeds/SE00004.sql
\ir ../../../../database/postgresql/seeds/SE00005.sql

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM core.parametro_valor v
        JOIN core.parametro_definicao d ON d.id = v.parametro_definicao_id
        JOIN organizacional.empresa e ON e.id = v.empresa_id
        WHERE e.codigo = 'EA' AND d.codigo = 'DSF_PRECISAO_QUANTIDADE' AND v.valor = '3' AND v.versao = 1
    ) THEN RAISE EXCEPTION 'Explicit value was not preserved'; END IF;
END $$;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM (VALUES
        (1, 'true', TRUE),
        (1, 'True', FALSE),
        (2, '-3', TRUE),
        (2, '03', FALSE),
        (3, '2.5000', TRUE),
        (3, '2.50001', TRUE),
        (3, '2.0000001', FALSE),
        (3, '1000000000000.000000', FALSE),
        (2, '9223372036854775807', TRUE),
        (2, '-9223372036854775808', TRUE),
        (2, '9223372036854775808', FALSE),
        (6, '23:59:59.123456', TRUE),
        (6, '23:59:59.1234567', FALSE),
        (8, '{}', TRUE),
        (8, '42', FALSE),
        (8, 'null', FALSE),
        (4, 'texto', TRUE),
        (5, '2024-02-29', TRUE),
        (5, '2023-02-29', FALSE),
        (6, '23:59:59', TRUE),
        (6, '24:00:00', FALSE),
        (7, 'A', TRUE),
        (8, '[1]', TRUE),
        (8, '{', FALSE)
    ) AS casos(tipo, valor, esperado)
    WHERE core.parametro_valido(CAST(tipo AS smallint), valor) <> esperado
    ) THEN RAISE EXCEPTION 'Typed parameter vector failed'; END IF;
END $$;

DO $$
BEGIN
    UPDATE core.parametro_valor
    SET valor = '5'
    WHERE parametro_definicao_id = (SELECT id FROM core.parametro_definicao WHERE codigo = 'DSF_PRECISAO_QUANTIDADE')
        AND empresa_id = (SELECT id FROM organizacional.empresa WHERE codigo = 'EA');
    RAISE EXCEPTION 'Out-of-range value accepted';
EXCEPTION WHEN SQLSTATE 'P0210' THEN
    IF SQLERRM <> 'parametro_incompativel' THEN RAISE; END IF;
END $$;
ROLLBACK;
SELECT 'DSF_RESULT|TS105|parametro_incompativel';
SELECT 'DSF_ROLLBACK|TS105';
