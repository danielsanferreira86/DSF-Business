-- SE00003 - Evento nativo de atualizacao de parametros.

INSERT INTO auditoria.tipo_evento (modulo_id, codigo, nome, descricao, nivel_minimo, criticidade, obrigatorio, ativo, criado_em_utc)
SELECT m.id, 'DSF_ATUALIZACAO_PARAMETRO', 'Atualizacao de parametro', 'Registro integral dos campos permitidos', 3, 3, TRUE, TRUE, CURRENT_TIMESTAMP
FROM core.modulo m
WHERE m.codigo = 'DSF_CORE'
    AND NOT EXISTS (SELECT 1 FROM auditoria.tipo_evento x WHERE x.codigo = 'DSF_ATUALIZACAO_PARAMETRO');
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM auditoria.tipo_evento e JOIN core.modulo m ON m.id = e.modulo_id WHERE m.codigo = 'DSF_CORE' AND e.codigo = 'DSF_ATUALIZACAO_PARAMETRO' AND e.nivel_minimo = 3 AND e.obrigatorio = TRUE) THEN RAISE EXCEPTION 'Native catalog conflict'; END IF;
END $$;
