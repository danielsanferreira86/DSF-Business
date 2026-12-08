-- SE00001 - Catalogos nativos, sem concessao de capacidade ou licenca.

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

IF EXISTS (SELECT 1 FROM core.modulo WITH (UPDLOCK, HOLDLOCK) WHERE codigo = 'DSF_CORE' AND (nativo = 0 OR obrigatorio = 0 OR ativo = 0))
    THROW 51201, 'Native Core conflict', 1;

INSERT INTO core.modulo (codigo, nome, descricao, nativo, obrigatorio, permite_web, permite_mobile, ativo, criado_em_utc)
SELECT 'DSF_CORE', 'Core', 'Infraestrutura comum', 1, 1, 1, 0, 1, SYSUTCDATETIME()
WHERE NOT EXISTS (SELECT 1 FROM core.modulo WHERE codigo = 'DSF_CORE');

INSERT INTO core.capacidade (codigo, nome, descricao, ativo, criado_em_utc)
SELECT c.codigo, c.codigo, c.codigo, 0, SYSUTCDATETIME()
FROM (VALUES
    ('MULTIORGANIZACAO'),
    ('MULTIEMPRESA'),
    ('MULTIFILIAL'),
    ('MOBILE_ONLINE'),
    ('BANCO_DISTRIBUIDO'),
    ('SINCRONIZACAO'),
    ('COMPARTILHAMENTO_DOMINIOS')
) AS c(codigo)
WHERE NOT EXISTS (
    SELECT 1 FROM core.capacidade existente WITH (UPDLOCK, HOLDLOCK)
    WHERE existente.codigo = c.codigo
);
