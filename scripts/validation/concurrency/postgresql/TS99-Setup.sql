BEGIN;
SET LOCAL TIME ZONE 'UTC';
DO $$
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
END $$;
COMMIT;

BEGIN;
DO $$
DECLARE
    org_id bigint;
BEGIN
    IF (
        SELECT COUNT(*)
        FROM core.historico_script
        WHERE categoria = 1 AND resultado = 2
    ) <> 22
        OR EXISTS (
            SELECT 1
            FROM core.implantacao
        )
        OR EXISTS (
            SELECT 1
            FROM seguranca.usuario
            WHERE categoria_usuario = 3
                AND posicao_administrativa IS NOT NULL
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
        '__TOKEN__',
        'Fixture de concorrencia',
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
        '__TOKEN__',
        'Fixture de concorrencia',
        '2026-01-01T00:00:00+00:00'
    FROM core.implantacao
    WHERE codigo = '__TOKEN__';
    IF NOT EXISTS (
        SELECT 1
        FROM core.implantacao
        WHERE codigo = '__TOKEN__'
    ) THEN
        RAISE EXCEPTION 'Missing fixture';
    END IF;
    SELECT id INTO STRICT org_id
    FROM (
        SELECT o.id
        FROM organizacional.organizacao o
        JOIN core.implantacao i
            ON i.id = o.implantacao_id
        WHERE i.codigo = '__TOKEN__'
            AND o.codigo = '__TOKEN__'
    ) AS fixture;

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
        lower('__TOKEN__') || '-base1',
        'Fixture de concorrencia',
        'fixture-inutilizavel',
        1,
        TRUE,
        '2026-01-01T00:00:00+00:00'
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
        lower('__TOKEN__') || '-base2',
        'Fixture de concorrencia',
        'fixture-inutilizavel',
        1,
        TRUE,
        '2026-01-01T00:00:00+00:00'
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
        lower('__TOKEN__') || '-base3',
        'Fixture de concorrencia',
        'fixture-inutilizavel',
        1,
        TRUE,
        '2026-01-01T00:00:00+00:00'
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
        lower('__TOKEN__') || '-a',
        'Fixture de concorrencia',
        'fixture-inutilizavel',
        2,
        TRUE,
        '2026-01-01T00:00:00+00:00'
    ),
        (
            org_id,
            3,
            NULL,
            lower('__TOKEN__') || '-b',
            'Fixture de concorrencia',
            'fixture-inutilizavel',
            2,
            TRUE,
            '2026-01-01T00:00:00+00:00'
        );
END $$;
COMMIT;
