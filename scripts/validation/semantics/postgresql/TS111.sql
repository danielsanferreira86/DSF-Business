BEGIN;
SET LOCAL TIME ZONE 'UTC';

DO $$
DECLARE
    criado timestamptz := '2026-01-01T00:00:00+00:00';
    prefixo text := 'dsf_' || replace(gen_random_uuid()::text, '-', '');
    implantacao bigint;
    org_a bigint;
    usuario_a bigint;
    v_perfil bigint;
    v_permissao bigint;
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

    INSERT INTO seguranca.perfil (
        organizacao_id,
        codigo,
        nome,
        nativo,
        protegido,
        criado_em_utc
    )
    VALUES (
        org_a,
        CONCAT('custom_', prefixo),
        'Fixture de seguranca',
        FALSE,
        FALSE,
        criado
    )
    RETURNING id INTO STRICT v_perfil;

    INSERT INTO seguranca.usuario_perfil (
        usuario_id,
        perfil_id,
        ativo,
        criado_em_utc
    )
    VALUES (usuario_a, v_perfil, TRUE, criado);

    IF (SELECT count(*) FROM seguranca.perfil WHERE organizacao_id IS NULL AND nativo
        AND protegido AND ativo AND codigo IN ('DSF_IMPLANTADOR', 'DSF_ADMINISTRADOR')) <> 2 THEN
        RAISE EXCEPTION 'Expected protected native profiles';
    END IF;
    INSERT INTO seguranca.permissao (modulo_id, codigo, nome, permite_web, permite_mobile, sensivel, delegavel, privilegio_nativo, ativo)
    SELECT id, prefixo, 'Fixture', true, false, false, true, false, true FROM core.modulo WHERE codigo = 'DSF_CORE'
    RETURNING id INTO STRICT v_permissao;
    INSERT INTO seguranca.perfil_permissao (perfil_id, permissao_id, ativo, criado_em_utc)
    VALUES (v_perfil, v_permissao, true, criado);

    UPDATE seguranca.perfil SET codigo = concat('v_', prefixo) WHERE id = v_perfil;
    IF NOT FOUND THEN RAISE EXCEPTION 'Profile missing'; END IF;
    IF NOT EXISTS (
        SELECT 1 FROM seguranca.usuario_perfil up
        JOIN seguranca.perfil_permissao pp ON pp.perfil_id = up.perfil_id
        JOIN seguranca.permissao p ON p.id = pp.permissao_id
        WHERE up.usuario_id = usuario_a AND up.perfil_id = v_perfil AND pp.permissao_id = v_permissao
            AND up.ativo AND pp.ativo AND p.ativo AND p.delegavel
    ) THEN RAISE EXCEPTION 'Links or permission changed'; END IF;
END $$;
ROLLBACK;
SELECT 'DSF_RESULT|TS111|vinculos_verificados';
SELECT 'DSF_ROLLBACK|TS111';
