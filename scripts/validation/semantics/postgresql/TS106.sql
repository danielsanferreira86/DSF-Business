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

INSERT INTO core.configuracao_implantacao (implantacao_id, perfil_implantacao, estrategia_identificacao, criado_em_utc)
VALUES ((SELECT id FROM core.implantacao WHERE codigo = 'DSF-SEMANTIC-TEST'), 2, 2, CURRENT_TIMESTAMP);

INSERT INTO core.capacidade (codigo, nome, descricao, ativo, criado_em_utc)
VALUES ('DSF_FIX_CAP', 'Fixture', 'Fixture', TRUE, CURRENT_TIMESTAMP);

INSERT INTO core.perfil_capacidade (perfil_implantacao, capacidade_id)
VALUES (2, (SELECT id FROM core.capacidade WHERE codigo = 'DSF_FIX_CAP'));

INSERT INTO core.implantacao_capacidade (implantacao_id, capacidade_id, habilitada, criado_em_utc)
VALUES ((SELECT id FROM core.implantacao WHERE codigo = 'DSF-SEMANTIC-TEST'), (SELECT id FROM core.capacidade WHERE codigo = 'DSF_FIX_CAP'), TRUE, CURRENT_TIMESTAMP);

INSERT INTO core.modulo (codigo, nome, descricao, nativo, obrigatorio, permite_web, permite_mobile, ativo, criado_em_utc)
VALUES ('DSF_FIX_MOD', 'Fixture', 'Fixture', FALSE, FALSE, TRUE, FALSE, TRUE, CURRENT_TIMESTAMP);

INSERT INTO core.modulo_capacidade (modulo_id, capacidade_id)
VALUES ((SELECT id FROM core.modulo WHERE codigo = 'DSF_FIX_MOD'), (SELECT id FROM core.capacidade WHERE codigo = 'DSF_FIX_CAP'));

INSERT INTO core.modulo_dependencia (modulo_id, modulo_requerido_id, criado_em_utc)
VALUES ((SELECT id FROM core.modulo WHERE codigo = 'DSF_FIX_MOD'), (SELECT id FROM core.modulo WHERE codigo = 'DSF_CORE'), CURRENT_TIMESTAMP);

INSERT INTO core.implantacao_modulo (implantacao_id, modulo_id, autorizado, criado_em_utc)
VALUES ((SELECT id FROM core.implantacao WHERE codigo = 'DSF-SEMANTIC-TEST'), (SELECT id FROM core.modulo WHERE codigo = 'DSF_CORE'), TRUE, CURRENT_TIMESTAMP);

INSERT INTO organizacional.empresa_modulo (empresa_id, modulo_id, habilitado, criado_em_utc)
VALUES ((SELECT id FROM organizacional.empresa WHERE codigo = 'EA'), (SELECT id FROM core.modulo WHERE codigo = 'DSF_CORE'), TRUE, CURRENT_TIMESTAMP);

INSERT INTO core.implantacao_modulo (implantacao_id, modulo_id, autorizado, criado_em_utc)
VALUES ((SELECT id FROM core.implantacao WHERE codigo = 'DSF-SEMANTIC-TEST'), (SELECT id FROM core.modulo WHERE codigo = 'DSF_FIX_MOD'), TRUE, CURRENT_TIMESTAMP);

INSERT INTO organizacional.empresa_modulo (empresa_id, modulo_id, habilitado, criado_em_utc)
VALUES ((SELECT id FROM organizacional.empresa WHERE codigo = 'EA'), (SELECT id FROM core.modulo WHERE codigo = 'DSF_FIX_MOD'), TRUE, CURRENT_TIMESTAMP);

DO $$
BEGIN
    UPDATE core.implantacao_capacidade SET habilitada = FALSE
    WHERE implantacao_id = (SELECT id FROM core.implantacao WHERE codigo = 'DSF-SEMANTIC-TEST') AND capacidade_id = (SELECT id FROM core.capacidade WHERE codigo = 'DSF_FIX_CAP');
    RAISE EXCEPTION 'Dependency was revoked';
EXCEPTION WHEN SQLSTATE 'P0194' THEN
    IF SQLERRM <> 'capacidade_requerida' THEN RAISE; END IF;
END $$;
ROLLBACK;
SELECT 'DSF_RESULT|TS106|capacidade_requerida';
SELECT 'DSF_ROLLBACK|TS106';
