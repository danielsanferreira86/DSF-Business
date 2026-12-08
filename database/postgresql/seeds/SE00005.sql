-- SE00005 - Escopos empresariais de precisao.

INSERT INTO core.parametro_escopo (parametro_definicao_id, tipo_escopo, criado_em_utc)
SELECT d.id, 3, CURRENT_TIMESTAMP
FROM core.parametro_definicao d
WHERE d.codigo IN ('DSF_PRECISAO_QUANTIDADE', 'DSF_PRECISAO_UNITARIO')
    AND NOT EXISTS (
        SELECT 1 FROM core.parametro_escopo s
        WHERE s.parametro_definicao_id = d.id AND s.tipo_escopo = 3
    );
