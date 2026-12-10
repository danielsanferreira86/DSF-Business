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

    hash_entrada := substring(hash_entrada FROM 1 FOR 31);

    IF octet_length(hash_entrada) <> 31 THEN
        RAISE EXCEPTION 'TS91: fixture must contain exactly 31 bytes';
    END IF;

    BEGIN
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
        );
        RAISE EXCEPTION 'TS91: invalid or duplicate digest was accepted';
    EXCEPTION WHEN SQLSTATE '23514' THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'ck_token_hash_tamanho' THEN
            RAISE;
        END IF;
    END;

    IF EXISTS (
        SELECT 1
        FROM seguranca.usuario_token
        WHERE usuario_id = usuario_a
    ) THEN
        RAISE EXCEPTION 'TS91: rejected INSERT left a token row';
    END IF;
    RAISE NOTICE 'DSF_RESULT|TS91|ck_token_hash_tamanho';
END $$;

ROLLBACK;
SELECT 'DSF_ROLLBACK|TS91';
