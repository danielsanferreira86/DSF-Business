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
            WHERE codigo = 'DSF-ORG-B'
        ),
        (
            SELECT id
            FROM cadastro.pessoa
            WHERE codigo = 'PJB'
        ),
        'EB',
        'EB',
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO organizacional.estabelecimento (
        organizacao_id,
        empresa_id,
        pessoa_id,
        codigo,
        nome_exibicao,
        tipo_estabelecimento,
        fuso_horario,
        ativo,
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
            FROM organizacional.empresa
            WHERE codigo = 'EA'
        ),
        (
            SELECT id
            FROM cadastro.pessoa
            WHERE codigo = 'PJ1'
        ),
        'MA',
        'MA',
        1,
        'UTC',
        TRUE,
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO organizacional.estabelecimento (
        organizacao_id,
        empresa_id,
        pessoa_id,
        codigo,
        nome_exibicao,
        tipo_estabelecimento,
        fuso_horario,
        ativo,
        criado_em_utc
    )
    VALUES (
        (
            SELECT id
            FROM organizacional.organizacao
            WHERE codigo = 'DSF-ORG-B'
        ),
        (
            SELECT id
            FROM organizacional.empresa
            WHERE codigo = 'EB'
        ),
        (
            SELECT id
            FROM cadastro.pessoa
            WHERE codigo = 'PJB'
        ),
        'MB',
        'MB',
        1,
        'UTC',
        TRUE,
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO organizacional.grupo_compartilhamento (
        organizacao_id,
        codigo,
        nome,
        criado_em_utc
    )
    VALUES ((
        SELECT id
        FROM organizacional.organizacao
        WHERE codigo = 'DSF-SEMANTIC-TEST'
    ), 'GA', 'GA', '2026-01-01T00:00:00+00:00');
    INSERT INTO organizacional.grupo_compartilhamento (
        organizacao_id,
        codigo,
        nome,
        criado_em_utc
    )
    VALUES ((
        SELECT id
        FROM organizacional.organizacao
        WHERE codigo = 'DSF-ORG-B'
    ), 'GB', 'GB', '2026-01-01T00:00:00+00:00');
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
        'DSF_TEST_ORG',
        'Test',
        'Test',
        TRUE,
        FALSE,
        TRUE,
        FALSE,
        TRUE,
        '2026-01-01T00:00:00+00:00'
    );
    INSERT INTO organizacional.dominio_compartilhamento (
        modulo_id,
        codigo,
        nome,
        descricao,
        ativo,
        criado_em_utc
    )
    SELECT
        id,
        'DSF_TEST_ORG',
        'Test',
        'Test',
        TRUE,
        '2026-01-01T00:00:00+00:00'
    FROM core.modulo
    WHERE codigo = 'DSF_TEST_ORG';
    INSERT INTO organizacional.politica_compartilhamento (
        organizacao_id,
        dominio_compartilhamento_id,
        estrategia,
        empresa_id,
        estabelecimento_id,
        grupo_compartilhamento_id,
        ativo,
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
            FROM organizacional.dominio_compartilhamento
            WHERE codigo = 'DSF_TEST_ORG'
        ),
        3,
        (
            SELECT id
            FROM organizacional.empresa
            WHERE codigo = 'EA'
        ),
        NULL,
        NULL,
        TRUE,
        '2026-01-01T00:00:00+00:00'
    );
    BEGIN
        INSERT INTO organizacional.politica_compartilhamento(
            organizacao_id,
            dominio_compartilhamento_id,
            estrategia,
            empresa_id,
            estabelecimento_id,
            grupo_compartilhamento_id,
            ativo,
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
                FROM organizacional.dominio_compartilhamento
                WHERE codigo = 'DSF_TEST_ORG'
            ),
            3,
            (
                SELECT id
                FROM organizacional.empresa
                WHERE codigo = 'EA'
            ),
            NULL,
            NULL,
            TRUE,
            '2026-01-01T00:00:00+00:00'
        );
        actual := 'accepted';
    EXCEPTION WHEN SQLSTATE '23505' THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
    END;
    RAISE NOTICE 'DSF_RESULT|TS71|%', actual;
END $$;
ROLLBACK;
SELECT 'DSF_ROLLBACK|TS71';
