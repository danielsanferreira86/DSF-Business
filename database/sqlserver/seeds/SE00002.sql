-- SE00002 - Perfis tecnicos nativos sem concessoes.

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

INSERT INTO seguranca.perfil (codigo, nome, nativo, protegido, ativo, criado_em_utc)
SELECT c.codigo, c.codigo, 1, 1, 1, SYSUTCDATETIME()
FROM (VALUES ('DSF_IMPLANTADOR'), ('DSF_ADMINISTRADOR')) AS c(codigo)
WHERE NOT EXISTS (
    SELECT 1 FROM seguranca.perfil x WITH (UPDLOCK, HOLDLOCK)
    WHERE x.organizacao_id IS NULL AND x.codigo = c.codigo
);
