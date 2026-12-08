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
SELECT 'cadastro.pessoa' AS tabela, count(*) AS quantidade
FROM cadastro.pessoa
UNION ALL
SELECT 'cadastro.pessoa_fisica' AS tabela, count(*) AS quantidade
FROM cadastro.pessoa_fisica
UNION ALL
SELECT 'core.implantacao' AS tabela, count(*) AS quantidade
FROM core.implantacao
UNION ALL
SELECT 'organizacional.organizacao' AS tabela, count(*) AS quantidade
FROM organizacional.organizacao
UNION ALL
SELECT 'seguranca.perfil' AS tabela, count(*) AS quantidade
FROM seguranca.perfil
UNION ALL
SELECT 'seguranca.usuario' AS tabela, count(*) AS quantidade
FROM seguranca.usuario
UNION ALL
SELECT 'seguranca.usuario_dispositivo' AS tabela, count(*) AS quantidade
FROM seguranca.usuario_dispositivo
UNION ALL
SELECT 'seguranca.usuario_mfa' AS tabela, count(*) AS quantidade
FROM seguranca.usuario_mfa
UNION ALL
SELECT 'seguranca.usuario_perfil' AS tabela, count(*) AS quantidade
FROM seguranca.usuario_perfil
UNION ALL
SELECT 'seguranca.usuario_sessao' AS tabela, count(*) AS quantidade
FROM seguranca.usuario_sessao
UNION ALL
SELECT 'seguranca.usuario_token' AS tabela, count(*) AS quantidade
FROM seguranca.usuario_token
ORDER BY tabela;
