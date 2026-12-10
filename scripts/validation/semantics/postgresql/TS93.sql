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
    hash_entrada bytea := sha256(convert_to(CONCAT('fixture-', prefixo), 'UTF8'));
    hash_prefixo bytea;
    hash_b bytea;
    hash_ausente bytea;
    token_a bigint;
    token_b bigint;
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

    -- Equal prefixes isolate the final byte, including a stored trailing zero.

    hash_prefixo := substring(hash_entrada FROM 1 FOR 31);
    hash_entrada := hash_prefixo || decode('00', 'hex');
    hash_b := hash_prefixo || decode('01', 'hex');
    hash_ausente := hash_prefixo || decode('02', 'hex');

    INSERT INTO seguranca.usuario_token (
        usuario_id,
        tipo_token,
        token_hash,
        criado_em_utc,
        expira_em_utc
    )
    VALUES (
        usuario_a,
        1,
        hash_entrada,
        criado,
        posterior
    )
    RETURNING id INTO STRICT token_a;

    INSERT INTO seguranca.usuario_token (
        usuario_id,
        tipo_token,
        token_hash,
        criado_em_utc,
        expira_em_utc
    )
    VALUES (
        usuario_a,
        1,
        hash_b,
        criado,
        posterior
    )
    RETURNING id INTO STRICT token_b;

    IF (
        SELECT COUNT(*)
        FROM seguranca.usuario_token
        WHERE token_hash = hash_entrada
    ) <> 1
        OR NOT EXISTS (
            SELECT 1
            FROM seguranca.usuario_token
            WHERE id = token_a
                AND usuario_id = usuario_a
                AND token_hash = hash_entrada
                AND octet_length(token_hash) = 32
        )
        OR (
            SELECT COUNT(*)
            FROM seguranca.usuario_token
            WHERE token_hash = hash_b
        ) <> 1
        OR NOT EXISTS (
            SELECT 1
            FROM seguranca.usuario_token
            WHERE id = token_b
                AND usuario_id = usuario_a
                AND token_hash = hash_b
                AND octet_length(token_hash) = 32
        )
        OR EXISTS (
            SELECT 1
            FROM seguranca.usuario_token
            WHERE token_hash = hash_ausente
        ) THEN
        RAISE EXCEPTION 'TS93: binary equality did not isolate each digest';
    END IF;
    RAISE NOTICE 'DSF_RESULT|TS93|accepted';
END $$;

ROLLBACK;
SELECT 'DSF_ROLLBACK|TS93';
