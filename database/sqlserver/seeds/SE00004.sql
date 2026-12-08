-- SE00004 - Definicoes de precisao operacional por empresa.

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

INSERT INTO core.parametro_categoria (codigo, nome, ativo, criado_em_utc)
SELECT 'DSF_PRECISAO', 'Precisao operacional', 1, SYSUTCDATETIME()
WHERE NOT EXISTS (SELECT 1 FROM core.parametro_categoria x WITH (UPDLOCK, HOLDLOCK) WHERE x.codigo = 'DSF_PRECISAO');

INSERT INTO core.parametro_definicao (
    modulo_id, categoria_id, codigo, nome, tipo_dado, valor_padrao, valor_minimo, valor_maximo,
    obrigatorio, sensivel, editavel, exige_reinicio, exige_justificativa, ativo, criado_em_utc
)
SELECT m.id, g.id, c.codigo, c.nome, 2, c.padrao, '0', '4', 1, 0, 1, 0, 1, 1, SYSUTCDATETIME()
FROM core.modulo m
CROSS JOIN core.parametro_categoria g
CROSS JOIN (VALUES
    ('DSF_PRECISAO_QUANTIDADE', 'Casas decimais da quantidade', '2'),
    ('DSF_PRECISAO_UNITARIO', 'Casas decimais do custo unitario', '4')
) AS c(codigo, nome, padrao)
WHERE m.codigo = 'DSF_CORE' AND g.codigo = 'DSF_PRECISAO'
    AND NOT EXISTS (SELECT 1 FROM core.parametro_definicao x WITH (UPDLOCK, HOLDLOCK) WHERE x.codigo = c.codigo);
IF EXISTS (SELECT 1 FROM core.parametro_definicao d JOIN core.modulo m ON m.id = d.modulo_id JOIN core.parametro_categoria g ON g.id = d.categoria_id WHERE d.codigo IN ('DSF_PRECISAO_QUANTIDADE', 'DSF_PRECISAO_UNITARIO') AND (d.tipo_dado <> 2 OR m.codigo <> 'DSF_CORE' OR g.codigo <> 'DSF_PRECISAO'))
    THROW 51220, 'Native catalog conflict', 1;
