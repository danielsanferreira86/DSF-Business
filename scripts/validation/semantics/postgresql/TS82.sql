BEGIN;
SET LOCAL TIME ZONE 'UTC';

DO $$
DECLARE
    criado timestamptz := '2026-01-01T00:00:00+00:00';
    posterior timestamptz := '2026-01-01T01:00:00+00:00';
    prefixo text := 'dsf_' || replace(gen_random_uuid()::text, '-', '');
    implantacao bigint;
    org_a bigint;
    usuario_a bigint;
    dispositivo bigint;
    usuario_b bigint;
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

    IF EXISTS (
        SELECT 1
        FROM seguranca.usuario
        WHERE categoria_usuario = 3
            AND posicao_administrativa IS NOT NULL
    ) THEN
        RAISE EXCEPTION 'Administrative positions must be free before this test';
    END IF;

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
        org_a,
        NULL,
        3,
        1,
        CONCAT(prefixo, '-a'),
        'Fixture de seguranca',
        'fixture-inutilizavel',
        1,
        TRUE,
        criado
    )
    RETURNING id INTO STRICT usuario_a;

    INSERT INTO seguranca.usuario_dispositivo (
        uuid,
        usuario_id,
        identificador_dispositivo,
        plataforma,
        canal_acesso,
        confiavel,
        primeiro_acesso_em_utc,
        ultimo_acesso_em_utc,
        ativo
    )
    VALUES (
        gen_random_uuid(),
        usuario_a,
        prefixo,
        'web',
        1,
        FALSE,
        criado,
        criado,
        TRUE
    )
    RETURNING id INTO STRICT dispositivo;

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
        org_a,
        NULL,
        3,
        2,
        CONCAT(prefixo, '-b'),
        'Fixture de seguranca',
        'fixture-inutilizavel',
        1,
        TRUE,
        criado
    )
    RETURNING id INTO STRICT usuario_b;

    BEGIN
        INSERT INTO seguranca.usuario_sessao (
            uuid,
            usuario_id,
            dispositivo_id,
            canal_acesso,
            iniciada_em_utc,
            ultima_atividade_em_utc,
            expira_em_utc
        )
        VALUES (
            gen_random_uuid(),
            usuario_b,
            dispositivo,
            1,
            criado,
            criado,
            posterior
        );
        RAISE EXCEPTION 'TS82: expected fk_sessao_usuario_dispositivo';
    EXCEPTION WHEN SQLSTATE '23503' THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'fk_sessao_usuario_dispositivo' THEN
            RAISE;
        END IF;
    END;
    RAISE NOTICE 'DSF_RESULT|TS82|fk_sessao_usuario_dispositivo';
END $$;

ROLLBACK;
SELECT 'DSF_ROLLBACK|TS82';
