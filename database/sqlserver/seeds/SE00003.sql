-- SE00003 - Evento nativo de atualizacao de parametros.

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

INSERT INTO auditoria.tipo_evento (modulo_id, codigo, nome, descricao, nivel_minimo, criticidade, obrigatorio, ativo, criado_em_utc)
SELECT m.id, 'DSF_ATUALIZACAO_PARAMETRO', 'Atualizacao de parametro', 'Registro integral dos campos permitidos', 3, 3, 1, 1, SYSUTCDATETIME()
FROM core.modulo m
WHERE m.codigo = 'DSF_CORE'
    AND NOT EXISTS (SELECT 1 FROM auditoria.tipo_evento x WITH (UPDLOCK, HOLDLOCK) WHERE x.codigo = 'DSF_ATUALIZACAO_PARAMETRO');
IF NOT EXISTS (SELECT 1 FROM auditoria.tipo_evento e JOIN core.modulo m ON m.id = e.modulo_id WHERE m.codigo = 'DSF_CORE' AND e.codigo = 'DSF_ATUALIZACAO_PARAMETRO' AND e.nivel_minimo = 3 AND e.obrigatorio = 1)
    THROW 51220, 'Native catalog conflict', 1;
