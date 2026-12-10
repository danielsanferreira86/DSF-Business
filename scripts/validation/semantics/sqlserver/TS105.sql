SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET NOCOUNT ON;
SET XACT_ABORT OFF;
IF DB_NAME() COLLATE Latin1_General_100_BIN2 <> 'dsf_business_test'
    OR ORIGINAL_LOGIN() <> 'dsf_test_migrator'
    OR SUSER_SNAME() <> 'dsf_test_migrator'
    OR USER_NAME() <> 'dsf_test_migrator'
    OR ISNULL(CONVERT(nvarchar(128), SERVERPROPERTY('InstanceName')), '') <> 'SQLEXPRESS'
    OR ISNULL(IS_SRVROLEMEMBER('sysadmin'), 1) <> 0
    OR ISNULL(IS_MEMBER('db_owner'), 1) <> 0
    THROW 51000, 'Wrong target', 1;
IF (
    SELECT COUNT(*)
    FROM core.historico_script
    WHERE categoria = 1 AND resultado = 2
) <> 25 OR EXISTS (
    SELECT 1
    FROM core.implantacao
)
    THROW 51001, 'Unexpected TEST baseline', 1;
BEGIN TRANSACTION;
INSERT INTO core.implantacao (
    uuid,
    codigo,
    descricao,
    situacao,
    criado_em_utc
)
VALUES (
    NEWID(),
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

INSERT INTO core.parametro_valor (parametro_definicao_id, tipo_escopo, implantacao_id, organizacao_id, empresa_id, valor, criado_em_utc)
SELECT d.id, 3, o.implantacao_id, o.id, e.id, '3', SYSUTCDATETIME()
FROM core.parametro_definicao d
CROSS JOIN organizacional.empresa e
JOIN organizacional.organizacao o ON o.id = e.organizacao_id
WHERE d.codigo = 'DSF_PRECISAO_QUANTIDADE' AND e.codigo = 'EA' AND o.codigo = 'DSF-SEMANTIC-TEST';

IF NOT EXISTS (
    SELECT 1 FROM core.parametro_valor v
    JOIN core.parametro_definicao d ON d.id = v.parametro_definicao_id
    JOIN organizacional.empresa e ON e.id = v.empresa_id
    WHERE e.codigo = 'EA' AND d.codigo = 'DSF_PRECISAO_QUANTIDADE' AND v.valor = '3' AND v.versao = 1
) THROW 51003, 'Explicit value was not preserved', 1;

:r "$(SeedRoot)/SE00004.sql"
:r "$(SeedRoot)/SE00005.sql"

IF NOT EXISTS (
    SELECT 1 FROM core.parametro_valor v
    JOIN core.parametro_definicao d ON d.id = v.parametro_definicao_id
    JOIN organizacional.empresa e ON e.id = v.empresa_id
    WHERE e.codigo = 'EA' AND d.codigo = 'DSF_PRECISAO_QUANTIDADE' AND v.valor = '3' AND v.versao = 1
) THROW 51003, 'Explicit value was not preserved', 1;

IF EXISTS (
    SELECT 1 FROM (VALUES
        (1, 'true', 1),
        (1, 'True', 0),
        (2, '-3', 1),
        (2, '03', 0),
        (3, '2.5000', 1),
        (3, '2.50001', 1),
        (3, '2.0000001', 0),
        (3, '1000000000000.000000', 0),
        (2, '9223372036854775807', 1),
        (2, '-9223372036854775808', 1),
        (2, '9223372036854775808', 0),
        (6, '23:59:59.123456', 1),
        (6, '23:59:59.1234567', 0),
        (8, '{}', 1),
        (8, '42', 0),
        (8, 'null', 0),
        (4, 'texto', 1),
        (5, '2024-02-29', 1),
        (5, '2023-02-29', 0),
        (6, '23:59:59', 1),
        (6, '24:00:00', 0),
        (7, 'A', 1),
        (8, '[1]', 1),
        (8, '{', 0)
    ) AS casos(tipo, valor, esperado)
    WHERE core.parametro_valido(CAST(tipo AS smallint), valor) <> esperado
) THROW 51003, 'Typed parameter vector failed', 1;

BEGIN TRY
    UPDATE core.parametro_valor
    SET valor = '5'
    WHERE parametro_definicao_id = (SELECT id FROM core.parametro_definicao WHERE codigo = 'DSF_PRECISAO_QUANTIDADE')
        AND empresa_id = (SELECT id FROM organizacional.empresa WHERE codigo = 'EA');
    THROW 51003, 'Out-of-range value accepted', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 51210 OR ERROR_MESSAGE() COLLATE Latin1_General_100_BIN2 <> 'parametro_incompativel' THROW;
END CATCH;
ROLLBACK TRANSACTION;
PRINT 'DSF_RESULT|TS105|parametro_incompativel';
PRINT 'DSF_ROLLBACK|TS105';
