SET NOCOUNT ON;
IF DB_NAME() COLLATE Latin1_General_100_BIN2 <> 'dsf_business_test'
    OR ORIGINAL_LOGIN() <> 'dsf_test_migrator'
    OR SUSER_SNAME() <> 'dsf_test_migrator'
    OR USER_NAME() <> 'dsf_test_migrator'
    OR ISNULL(CONVERT(nvarchar(128), SERVERPROPERTY('InstanceName')), '') <> 'SQLEXPRESS'
    OR ISNULL(IS_SRVROLEMEMBER('sysadmin'), 1) <> 0
    OR ISNULL(IS_MEMBER('db_owner'), 1) <> 0
    THROW 51000, 'Wrong target', 1;
SELECT 'cadastro.pessoa' AS tabela, COUNT_BIG(*) AS quantidade
FROM cadastro.pessoa
UNION ALL
SELECT 'cadastro.pessoa_fisica' AS tabela, COUNT_BIG(*) AS quantidade
FROM cadastro.pessoa_fisica
UNION ALL
SELECT 'core.implantacao' AS tabela, COUNT_BIG(*) AS quantidade
FROM core.implantacao
UNION ALL
SELECT 'organizacional.organizacao' AS tabela, COUNT_BIG(*) AS quantidade
FROM organizacional.organizacao
UNION ALL
SELECT 'seguranca.perfil' AS tabela, COUNT_BIG(*) AS quantidade
FROM seguranca.perfil
UNION ALL
SELECT 'seguranca.usuario' AS tabela, COUNT_BIG(*) AS quantidade
FROM seguranca.usuario
UNION ALL
SELECT 'seguranca.usuario_dispositivo' AS tabela, COUNT_BIG(*) AS quantidade
FROM seguranca.usuario_dispositivo
UNION ALL
SELECT 'seguranca.usuario_mfa' AS tabela, COUNT_BIG(*) AS quantidade
FROM seguranca.usuario_mfa
UNION ALL
SELECT 'seguranca.usuario_perfil' AS tabela, COUNT_BIG(*) AS quantidade
FROM seguranca.usuario_perfil
UNION ALL
SELECT 'seguranca.usuario_sessao' AS tabela, COUNT_BIG(*) AS quantidade
FROM seguranca.usuario_sessao
UNION ALL
SELECT 'seguranca.usuario_token' AS tabela, COUNT_BIG(*) AS quantidade
FROM seguranca.usuario_token
ORDER BY tabela;
