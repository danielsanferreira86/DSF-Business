-- SE00005 - Escopos empresariais de precisao.

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

INSERT INTO core.parametro_escopo (parametro_definicao_id, tipo_escopo, criado_em_utc)
SELECT d.id, 3, SYSUTCDATETIME()
FROM core.parametro_definicao d
WHERE d.codigo IN ('DSF_PRECISAO_QUANTIDADE', 'DSF_PRECISAO_UNITARIO')
    AND NOT EXISTS (
        SELECT 1 FROM core.parametro_escopo s WITH (UPDLOCK, HOLDLOCK)
        WHERE s.parametro_definicao_id = d.id AND s.tipo_escopo = 3
    );
