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
    actual text;
BEGIN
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

    -- Require a server-side lock timeout on the competing INSERT before retrying.
    PERFORM set_config('lock_timeout', '5s', TRUE);
    BEGIN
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
            4,
            lower('__TOKEN__') || '-b',
            'Fixture de concorrencia',
            'fixture-inutilizavel',
            1,
            TRUE,
            '2026-01-01T00:00:00+00:00'
        );
        RAISE EXCEPTION 'Expected the competing INSERT to wait';
    EXCEPTION WHEN SQLSTATE '55P03' THEN
        NULL;
    END;

    PERFORM set_config('lock_timeout', '40s', TRUE);
    BEGIN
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
            4,
            lower('__TOKEN__') || '-b',
            'Fixture de concorrencia',
            'fixture-inutilizavel',
            1,
            TRUE,
            '2026-01-01T00:00:00+00:00'
        );
        RAISE EXCEPTION 'Expected unique index ux_usuario_posicao_admin';
    EXCEPTION WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS actual = CONSTRAINT_NAME;
        IF actual IS DISTINCT FROM 'ux_usuario_posicao_admin' THEN
            RAISE;
        END IF;
    END;
END $$;
ROLLBACK;
SELECT 'DSF_INSERT_WAIT_OBSERVED';
SELECT 'DSF_EXPECTED_REJECTION|23505|ux_usuario_posicao_admin';
