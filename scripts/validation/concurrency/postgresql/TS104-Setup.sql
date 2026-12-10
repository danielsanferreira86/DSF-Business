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
BEGIN
    IF (
        SELECT COUNT(*)
        FROM core.historico_script
        WHERE categoria = 1 AND resultado = 2
    ) <> 24
        OR EXISTS (
            SELECT 1
            FROM core.implantacao
        )
        OR EXISTS (
            SELECT 1
            FROM seguranca.usuario
            WHERE categoria_usuario = 1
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
END $$;
INSERT INTO core.modulo (codigo, nome, descricao, nativo, obrigatorio, permite_web, permite_mobile, ativo, criado_em_utc)
SELECT c.codigo, c.codigo, 'Fixture DSF', false, false, true, false, true, CURRENT_TIMESTAMP
FROM (VALUES ('__TOKEN__-A'), ('__TOKEN__-B')) AS c(codigo);
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM core.capacidade WHERE codigo = 'MULTIORGANIZACAO')
        OR NOT EXISTS (SELECT 1 FROM core.parametro_definicao WHERE codigo = 'DSF_PRECISAO_QUANTIDADE') THEN
        RAISE EXCEPTION 'Native catalogs required for contention test';
    END IF;
END $$;
COMMIT;
