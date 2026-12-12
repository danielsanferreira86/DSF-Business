-- SE00006 - Evento nativo de criacao de usuario.

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

INSERT INTO auditoria.tipo_evento (modulo_id, codigo, nome, descricao, nivel_minimo, criticidade, obrigatorio, ativo, criado_em_utc)
SELECT m.id, 'DSF_CRIACAO_USUARIO', 'Criacao de usuario', 'Criacao de usuario com auditoria dos campos permitidos', 3, 3, 1, 1, SYSUTCDATETIME()
FROM core.modulo m
WHERE m.codigo = 'DSF_CORE'
    AND NOT EXISTS (SELECT 1 FROM auditoria.tipo_evento x WITH (UPDLOCK, HOLDLOCK) WHERE x.codigo = 'DSF_CRIACAO_USUARIO');
IF NOT EXISTS (SELECT 1 FROM auditoria.tipo_evento e JOIN core.modulo m ON m.id = e.modulo_id WHERE m.codigo = 'DSF_CORE' AND e.codigo = 'DSF_CRIACAO_USUARIO' AND e.nivel_minimo = 3 AND e.obrigatorio = 1 AND e.criticidade = 3 AND e.ativo = 1)
    THROW 51220, 'Native catalog conflict', 1;
